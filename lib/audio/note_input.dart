import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../calibration/calibration_profile.dart';
import '../instrument/handpan_scale.dart';
import '../instrument/scales/d_kurd_10.dart';
import '../progress/progress.dart';
import 'clock.dart';
import 'note_classifier.dart';
import 'onset_analyzer.dart';

/// A note (or tak) the player played.
class NoteEvent {
  const NoteEvent({
    required this.note,
    required this.timeUs,
    required this.loudnessDb,
    this.classification,
  });

  /// Scale index, or `tak` (-1).
  final int note;

  /// Time of the strike on the [nowUs] clock.
  final int timeUs;
  final double loudnessDb;

  /// Null for simulated (tapped) input.
  final Classification? classification;

  bool get simulated => classification == null;

  /// Whether this event counts as [expected]; see [matchesExpected].
  bool matches(int expected, {int? previousExpected}) {
    if (note == expected) return true;
    final c = classification;
    return c != null &&
        matchesExpected(c, expected, previousExpected: previousExpected);
  }
}

enum MicState { off, starting, listening, denied, error }

final currentScaleProvider = Provider<HandpanScale>(
  (ref) => scaleRegistry[ref.watch(selectedScaleIdProvider)]!,
);

final noteInputProvider = Provider<NoteInput>((ref) {
  final input = NoteInput(
    scale: ref.watch(currentScaleProvider),
    calibration: ref.read(calibrationProvider),
  );
  // Keep the same instance (and microphone) when the calibration changes.
  ref.listen(calibrationProvider, (_, profile) => input.calibration = profile);
  ref.onDispose(input.dispose);
  return input;
});

/// Listens to the microphone and turns strikes into [NoteEvent]s.
///
/// Screens that need input call [acquire] and [release]; the microphone is
/// on while at least one screen holds it.
class NoteInput {
  NoteInput({required this.scale, CalibrationProfile? calibration})
    // ignore: prefer_initializing_formals
    : _calibration = calibration;

  final HandpanScale scale;
  CalibrationProfile? _calibration;

  CalibrationProfile? get calibration => _calibration;

  set calibration(CalibrationProfile? profile) {
    _calibration = profile;
    if (_analyzer != null) {
      _analyzer!.config = _analyzer!.config.copyWith(
        noiseFloorDb: profile?.noiseFloorDb ?? -60,
      );
      _classifier = NoteClassifier(
        scale: scale,
        sampleRate: _sampleRate,
        calibration: profile,
      );
    }
  }

  final _events = StreamController<NoteEvent>.broadcast();
  final _analyses = StreamController<(OnsetAnalysis, int)>.broadcast();
  final state = ValueNotifier(MicState.off);

  /// Latest input level in dBFS.
  final level = ValueNotifier<double>(-120);

  Stream<NoteEvent> get events => _events.stream;

  /// Sample rate of the microphone stream.
  double get sampleRate => _sampleRate;

  /// Raw analyses with their timestamps, used by calibration.
  Stream<(OnsetAnalysis, int)> get analyses => _analyses.stream;

  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _subscription;
  OnsetAnalyzer? _analyzer;
  NoteClassifier? _classifier;
  double _sampleRate = 44100;
  int _samples = 0;
  int? _streamStartUs;
  int? _carry;
  int _holders = 0;
  int _mutedUntilUs = 0;

  /// Ignore input until [duration] from now (while the phone makes sound).
  void muteFor(Duration duration) {
    final until = nowUs() + duration.inMicroseconds;
    if (until > _mutedUntilUs) _mutedUntilUs = until;
  }

  bool get isMuted => nowUs() < _mutedUntilUs;

  /// Simulates a strike, e.g. from tapping the diagram.
  void simulate(int note, {double loudnessDb = -20}) {
    _events.add(NoteEvent(note: note, timeUs: nowUs(), loudnessDb: loudnessDb));
  }

  Future<void> acquire() async {
    _holders++;
    if (_holders == 1) await _start();
  }

  Future<void> release() async {
    _holders = (_holders - 1).clamp(0, 1 << 30);
    if (_holders == 0) await _stop();
  }

  Future<void> _start() async {
    state.value = MicState.starting;
    final recorder = _recorder ??= AudioRecorder();
    try {
      if (!await recorder.hasPermission()) {
        state.value = MicState.denied;
        return;
      }
      await recorder.setOnConfigChanged((config) {
        if (config.sampleRate.toDouble() != _sampleRate) {
          _sampleRate = config.sampleRate.toDouble();
          _resetAnalysis();
        }
      });
      _resetAnalysis();
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 44100,
          numChannels: 1,
          androidConfig: AndroidRecordConfig(
            // The `unprocessed` source returns pure silence on some phones
            // (e.g. Fairphone 6), so use the plain microphone.
            audioSource: AndroidAudioSource.mic,
            manageBluetooth: false,
          ),
        ),
      );
      if (_holders == 0) {
        await recorder.stop();
        state.value = MicState.off;
        return;
      }
      _subscription = stream.listen(
        _onData,
        onError: (Object e) {
          debugPrint('Microphone error: $e');
          state.value = MicState.error;
        },
      );
      state.value = MicState.listening;
    } on Object catch (e) {
      debugPrint('Could not start microphone: $e');
      state.value = MicState.error;
    }
  }

  Future<void> _stop() async {
    await _subscription?.cancel();
    _subscription = null;
    try {
      await _recorder?.stop();
    } on Object catch (e) {
      debugPrint('Could not stop microphone: $e');
    }
    state.value = MicState.off;
    level.value = -120;
  }

  void _resetAnalysis() {
    _analyzer = OnsetAnalyzer(
      sampleRate: _sampleRate,
      config: OnsetConfig(noiseFloorDb: calibration?.noiseFloorDb ?? -60),
    );
    _classifier = NoteClassifier(
      scale: scale,
      sampleRate: _sampleRate,
      calibration: calibration,
    );
    _samples = 0;
    _streamStartUs = null;
    _carry = null;
  }

  void _onData(Uint8List bytes) {
    // PCM 16 bit little endian; a chunk may end in the middle of a sample.
    var offset = 0;
    final count = (bytes.length + (_carry == null ? 0 : 1)) ~/ 2;
    final samples = Float64List(count);
    var i = 0;
    if (_carry != null && bytes.isNotEmpty) {
      samples[i++] = ((bytes[0] << 8 | _carry!).toSigned(16)) / 32768;
      offset = 1;
      _carry = null;
    }
    for (; offset + 1 < bytes.length; offset += 2) {
      samples[i++] =
          ((bytes[offset + 1] << 8 | bytes[offset]).toSigned(16)) / 32768;
    }
    if (offset < bytes.length) _carry = bytes[offset];
    process(Float64List.sublistView(samples, 0, i));
  }

  /// Feeds samples (also used by tests and the debug tuner).
  @visibleForTesting
  void process(Float64List samples) {
    final analyzer = _analyzer;
    final classifier = _classifier;
    if (analyzer == null || classifier == null) return;
    _samples += samples.length;
    // The smallest observed (arrival time - stream position) is the best
    // estimate of when the stream started on the app clock.
    final start = nowUs() - (_samples / _sampleRate * 1e6).round();
    if (_streamStartUs == null || start < _streamStartUs!) {
      _streamStartUs = start;
    }
    final analyses = analyzer.addSamples(samples);
    level.value = analyzer.currentLevelDb;
    for (final analysis in analyses) {
      final timeUs =
          _streamStartUs! + (analysis.sampleIndex / _sampleRate * 1e6).round();
      if (timeUs < _mutedUntilUs) continue;
      _analyses.add((analysis, timeUs));
      final classification = classifier.classify(analysis);
      final note = classification.note;
      if (note == null) continue;
      _events.add(
        NoteEvent(
          note: note,
          timeUs: timeUs,
          loudnessDb: analysis.loudnessDb,
          classification: classification,
        ),
      );
    }
  }

  /// Starts analysis without a microphone (tests).
  @visibleForTesting
  void startForTest(double sampleRate) {
    _sampleRate = sampleRate;
    _resetAnalysis();
  }

  void dispose() {
    _stop();
    _recorder?.dispose();
    _events.close();
    _analyses.close();
  }
}
