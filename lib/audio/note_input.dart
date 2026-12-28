import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../calibration/calibration_profile.dart';
import '../instrument/handpan_scale.dart';
import '../instrument/instrument_setup.dart';
import '../settings.dart';
import '../curriculum/models.dart' show tak;
import 'clock.dart';
import 'dsp.dart';
import 'note_classifier.dart';
import 'onset_analyzer.dart';
import 'strike_gate.dart';

export '../instrument/instrument_setup.dart' show currentScaleProvider;

/// Build with `--dart-define=AUDIO_LOG=true` to log every onset (see
/// `adb logcat -s flutter`) and record the microphone to the phone's
/// Download folder, for tuning detection on a real device. Every lesson is
/// unlocked in such a build. To install it next to the released app:
///
/// ```sh
/// flutter build apk --release --dart-define=AUDIO_LOG=true \
///   --android-project-arg=testApp=true
/// ```
const audioLogging = bool.fromEnvironment('AUDIO_LOG');

/// A note (or tak) the player played.
class NoteEvent {
  const NoteEvent({
    required this.note,
    required this.timeUs,
    required this.loudnessDb,
    this.classification,
    this.faint = false,
  });

  /// Scale index, or `tak` (-1).
  final int note;

  /// Time of the strike on the [nowUs] clock.
  final int timeUs;
  final double loudnessDb;

  /// Null for simulated (tapped) input.
  final Classification? classification;

  /// Much quieter than a normal strike: more likely the handpan being
  /// handled (picked up, put down, brushed) than played, so it is never
  /// counted as a mistake.
  final bool faint;

  bool get simulated => classification == null;

  /// Whether this event counts as [expected]; see [matchesExpected].
  bool matches(int expected, {int? previousExpected}) {
    if (note == expected) return true;
    final c = classification;
    return c != null &&
        matchesExpected(c, expected, previousExpected: previousExpected);
  }

  /// How this event compares to [expected]; see [judgeClassification].
  /// Tapped input is always sure.
  Judgement judge(int expected, {int? previousExpected}) {
    final c = classification;
    if (c == null) {
      return note == expected ? Judgement.correct : Judgement.wrong;
    }
    final judgement = judgeClassification(
      c,
      expected,
      previousExpected: previousExpected,
    );
    return faint && judgement == Judgement.wrong ? Judgement.unsure : judgement;
  }
}

enum MicState { off, starting, listening, denied, error }

final noteInputProvider = Provider<NoteInput>((ref) {
  // The orientation only changes the drawing, so only rebuild for new notes.
  ref.watch(currentScaleProvider.select((s) => s.id));
  final input = NoteInput(
    scale: ref.read(currentScaleProvider),
    calibration: ref.read(calibrationProvider),
    sensitivity: ref.read(settingsProvider).sensitivity,
  );
  ref.listen(
    settingsProvider.select((s) => s.sensitivity),
    (_, value) => input.sensitivity = value,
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
  // The private fields have setters with side effects.
  // ignore_for_file: prefer_initializing_formals
  NoteInput({
    required this.scale,
    CalibrationProfile? calibration,
    double sensitivity = 0.5,
  }) : _calibration = calibration,
       _sensitivity = sensitivity;

  final HandpanScale scale;
  CalibrationProfile? _calibration;

  CalibrationProfile? get calibration => _calibration;

  double _sensitivity;
  late final StrikeGate _gate = StrikeGate(minLoudnessDb: _minLoudnessDb);

  /// 0 = only clear, loud strikes count, 1 = very sensitive.
  double get sensitivity => _sensitivity;

  set sensitivity(double value) {
    _sensitivity = value.clamp(0, 1);
    _gate.minLoudnessDb = _minLoudnessDb;
    _classifier = _makeClassifier();
  }

  /// Minimum strike loudness: well above the noise floor and not far below
  /// a normal strike.
  ///
  /// On a phone, typing, talking and other room sounds reach -50..-28 dB,
  /// while strikes reach -25..-9 dB (soft..hard) and the ringing of a
  /// strike makes extra onsets ~20 dB below it. So the bar is set relative
  /// to the player's normal strike (from calibration, or a typical level).
  /// Sounds less than this far above the quietest accepted level are
  /// [NoteEvent.faint]. Picking up a handpan makes the ding ring at about
  /// -26 dB on a phone, while it is played at about -10 dB.
  static const faintMarginDb = 10.0;

  /// Faint sounds must match a note at least this well to count at all.
  /// Moving the phone gave ~0.5 for the ding; soft strikes score 0.9+.
  static const faintMinScore = 0.75;

  static bool isFaint(double loudnessDb, double minLoudnessDb) =>
      loudnessDb < minLoudnessDb + faintMarginDb;

  /// Whether a faint sound is more likely the phone or handpan being moved
  /// than a soft strike: such thumps only vaguely resemble the low notes,
  /// while soft strikes still match their note clearly.
  static bool isHandlingNoise(Classification c) =>
      c.note != tak && c.confidence < faintMinScore;

  double get _minLoudnessDb {
    final shift = (0.5 - _sensitivity) * 20; // ±10 dB
    final profile = _calibration;
    final aboveNoise = (profile?.noiseFloorDb ?? -60) + 15;
    final belowNormal = (profile?.normalLevelDb ?? typicalStrikeDb) - 18;
    return (aboveNoise > belowNormal ? aboveNoise : belowNormal) + shift;
  }

  /// Loudness of a normal strike on a phone near the handpan, for players
  /// who have not calibrated.
  static const typicalStrikeDb = -12.0;

  /// Required similarity to a note template: 0.6 (strict) .. 0.4 (sensitive).
  double get _minConfidence => 0.6 - 0.2 * _sensitivity;

  NoteClassifier _makeClassifier() => NoteClassifier(
    scale: scale,
    sampleRate: _sampleRate,
    calibration: _calibration,
    minConfidence: _minConfidence,
  );

  set calibration(CalibrationProfile? profile) {
    _calibration = profile;
    if (_analyzer != null) {
      _analyzer!.config = _analyzer!.config.copyWith(
        noiseFloorDb: profile?.noiseFloorDb ?? -60,
      );
      _classifier = _makeClassifier();
    }
    _gate.minLoudnessDb = _minLoudnessDb;
  }

  final _events = StreamController<NoteEvent>.broadcast();
  final _analyses = StreamController<(OnsetAnalysis, int)>.broadcast();
  final _sampleChunks = StreamController<(int, Float64List)>.broadcast();
  final state = ValueNotifier(MicState.off);

  /// Latest input level in dBFS.
  final level = ValueNotifier<double>(-120);

  Stream<NoteEvent> get events => _events.stream;

  /// Sample rate of the microphone stream.
  double get sampleRate => _sampleRate;

  /// Raw analyses with their timestamps, used by calibration.
  Stream<(OnsetAnalysis, int)> get analyses => _analyses.stream;

  /// Raw samples with the index of their first sample (the same count as
  /// [OnsetAnalysis.sampleIndex]; it restarts at 0 with the stream).
  Stream<(int, Float64List)> get sampleChunks => _sampleChunks.stream;

  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _subscription;
  OnsetAnalyzer? _analyzer;
  NoteClassifier? _classifier;
  double _sampleRate = 44100;
  int _samples = 0;
  int? _streamStartUs;
  int? _windowStartUs;
  int _windowSamples = 0;
  bool _disposed = false;
  int? _carry;
  int _holders = 0;
  int? _mutedUntilUs;

  /// Ignore input until [duration] from now (while the phone makes sound).
  void muteFor(Duration duration) {
    final until = nowUs() + duration.inMicroseconds;
    if (_mutedUntilUs == null || until > _mutedUntilUs!) _mutedUntilUs = until;
  }

  LowPass? _clickFilter;
  int? _clicksUntilUs;

  /// Filters metronome clicks out of what is heard until [untilUs] on the
  /// [nowUs] clock, so the player can strike along with them. Null: until
  /// told otherwise.
  ///
  /// The clicks would never be taken for notes (they fade too fast), but one
  /// just before a strike can hide it, or make it seem as early as the click.
  void filterClicks({int? untilUs}) =>
      _clicksUntilUs = untilUs ?? 0x1fffffffffffff;

  void stopFilteringClicks() => _clicksUntilUs = null;

  /// Below the metronome's clicks. Notes are still told apart by their lower
  /// partials.
  static const clickCutoffHz = 1000.0;

  /// The last [_recentSeconds] of raw samples, for [hearClick].
  final List<Float64List> _recent = [];
  int _recentLength = 0;
  static const _recentSeconds = 2;

  /// When a click of [frequency], sent to the speaker at [sentUs], was heard
  /// by the microphone; null if it was not (e.g. with headphones).
  ///
  /// Call it at least [clickSearch] after [sentUs]. The time is comparable to
  /// [NoteEvent.timeUs], so it includes the delay of the microphone.
  int? hearClick(int sentUs, double frequency) {
    final streamStart = _streamStartUs;
    if (streamStart == null) return null;
    final samples = Float64List(_recentLength);
    var offset = 0;
    for (final chunk in _recent) {
      samples.setAll(offset, chunk);
      offset += chunk.length;
    }
    final first = _samples - _recentLength;
    int indexOf(int us) =>
        ((us - streamStart) / 1e6 * _sampleRate).round() - first;
    final from = indexOf(sentUs);
    final to = math.min(
      indexOf(sentUs + clickSearch.inMicroseconds),
      samples.length,
    );
    if (from < 0 || to - from < 0.1 * _sampleRate) return null;
    final at = findToneBurst(
      Float64List.sublistView(samples, from, to),
      frequency,
      _sampleRate,
    );
    if (at == null) return null;
    return streamStart + ((first + from + at) / _sampleRate * 1e6).round();
  }

  /// How long after it was sent a click is looked for.
  static const clickSearch = Duration(milliseconds: 420);

  bool get isMuted => _isMutedAt(nowUs());

  bool _isMutedAt(int timeUs) =>
      _mutedUntilUs != null && timeUs < _mutedUntilUs!;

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
          _restart();
        },
        // E.g. a phone call or another app took the microphone.
        onDone: _restart,
        cancelOnError: true,
      );
      state.value = MicState.listening;
    } on Object catch (e) {
      debugPrint('Could not start microphone: $e');
      state.value = MicState.error;
    }
  }

  bool _restarting = false;

  /// Restarts the stream after it ended or failed while still needed.
  Future<void> _restart() async {
    if (_restarting) return;
    _restarting = true;
    _subscription = null;
    state.value = MicState.error;
    level.value = -120;
    try {
      await _recorder?.stop();
    } on Object catch (_) {}
    await Future<void>.delayed(const Duration(seconds: 1));
    _restarting = false;
    if (_holders > 0 && _subscription == null && !_disposed) await _start();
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
    if (audioLogging) debugPrint('mic: stream starts at byte $_dumpedBytes');
    _analyzer = OnsetAnalyzer(
      sampleRate: _sampleRate,
      config: OnsetConfig(noiseFloorDb: calibration?.noiseFloorDb ?? -60),
    );
    _clickFilter = LowPass(cutoff: clickCutoffHz, sampleRate: _sampleRate);
    _recent.clear();
    _recentLength = 0;
    _classifier = _makeClassifier();
    _samples = 0;
    _streamStartUs = null;
    _windowStartUs = null;
    _windowSamples = 0;
    _carry = null;
  }

  void _onData(Uint8List bytes) {
    if (audioLogging) _dump(bytes);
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
    if (_sampleChunks.hasListener) _sampleChunks.add((_samples, samples));
    _samples += samples.length;
    // The smallest observed (arrival time - stream position) is the best
    // estimate of when the stream started on the app clock.
    final start = nowUs() - (_samples / _sampleRate * 1e6).round();
    if (_streamStartUs == null || start < _streamStartUs!) {
      _streamStartUs = start;
    }
    // Re-anchor every few seconds to the best estimate of that period, so
    // clock drift and lost samples don't shift timestamps for good.
    if (_windowStartUs == null || start < _windowStartUs!) {
      _windowStartUs = start;
    }
    _windowSamples += samples.length;
    if (_windowSamples >= 5 * _sampleRate) {
      _streamStartUs = _windowStartUs;
      _windowStartUs = null;
      _windowSamples = 0;
    }
    _recent.add(Float64List.fromList(samples));
    _recentLength += samples.length;
    while (_recentLength - _recent.first.length >
        _recentSeconds * _sampleRate) {
      _recentLength -= _recent.removeAt(0).length;
    }
    // Always runs, so its state is right when it is switched on.
    final filtered = _clickFilter!.process(samples);
    final chunkUs = _streamStartUs! + ((_samples / _sampleRate) * 1e6).round();
    final clicking = _clicksUntilUs != null && chunkUs < _clicksUntilUs!;
    final analyses = analyzer.addSamples(clicking ? filtered : samples);
    level.value = analyzer.currentLevelDb;
    for (final analysis in analyses) {
      final timeUs =
          _streamStartUs! + (analysis.sampleIndex / _sampleRate * 1e6).round();
      if (_isMutedAt(timeUs)) continue;
      _analyses.add((analysis, timeUs));
      final accepted = _gate.accept(timeUs, analysis.loudnessDb);
      final classification = classifier.classify(analysis);
      if (audioLogging) _log(analysis, classification, accepted: accepted);
      if (audioLogging) {
        debugPrint('onset sample ${analysis.sampleIndex} at ${timeUs}us');
      }
      if (!accepted) continue;
      final note = classification.note;
      if (note == null) continue;
      final faint = isFaint(analysis.loudnessDb, _gate.minLoudnessDb);
      if (faint && isHandlingNoise(classification)) continue;
      _events.add(
        NoteEvent(
          note: note,
          timeUs: timeUs,
          loudnessDb: analysis.loudnessDb,
          classification: classification,
          faint: faint,
        ),
      );
    }
  }

  RandomAccessFile? _dumpFile;
  bool _dumpFailed = false;
  int _dumpedBytes = 0;

  /// Appends the raw microphone stream (PCM 16 bit, mono) to a file that
  /// `adb pull` can reach.
  void _dump(Uint8List bytes) {
    if (_dumpFailed) return;
    if (_dumpFile == null) {
      for (final dir in [
        '/storage/emulated/0/Download',
        '/storage/emulated/0/Android/data/dev.spydon.open_handpan/files',
        Directory.systemTemp.path,
      ]) {
        try {
          final stamp = DateTime.now().millisecondsSinceEpoch;
          final path =
              '$dir/open_handpan_mic_${_sampleRate.round()}_$stamp.raw';
          Directory(dir).createSync(recursive: true);
          _dumpFile = File(path).openSync(mode: FileMode.append);
          debugPrint('Recording the microphone to $path');
          // The calibration it was analysed with, to replay it offline.
          if (calibration case final profile?) {
            File(path.replaceFirst('.raw', '.calibration.json'))
                .writeAsStringSync(jsonEncode(profile.toJson()));
          }
          break;
        } on Object catch (e) {
          debugPrint('Cannot record to $dir: $e');
        }
      }
      if (_dumpFile == null) {
        _dumpFailed = true;
        return;
      }
    }
    _dumpFile!.writeFromSync(bytes);
    _dumpedBytes += bytes.length;
  }

  void _log(OnsetAnalysis a, Classification c, {required bool accepted}) {
    final ranked = [for (var i = 0; i < scale.length; i++) i]
      ..sort((x, y) => c.scores[y].compareTo(c.scores[x]));
    String score(int i) => '$i:${c.scores[i].toStringAsFixed(2)}';
    debugPrint(
      'onset ${(a.sampleIndex / _sampleRate).toStringAsFixed(2)}s '
      'loud ${a.loudnessDb.toStringAsFixed(1)} dB '
      '(min ${_gate.minLoudnessDb.toStringAsFixed(1)}) '
      'decay ${a.decayDbPerSecond.toStringAsFixed(0)} dB/s '
      'window ${a.windowLength} best ${score(ranked[0])} ${score(ranked[1])} '
      'tak ${c.scores.last.toStringAsFixed(2)} '
      '-> ${accepted ? c.note : 'gated'}',
    );
  }

  /// Starts analysis without a microphone (tests).
  @visibleForTesting
  void startForTest(double sampleRate) {
    _sampleRate = sampleRate;
    _resetAnalysis();
  }

  void dispose() {
    _disposed = true;
    _stop();
    _recorder?.dispose();
    _events.close();
    _analyses.close();
    _sampleChunks.close();
  }
}
