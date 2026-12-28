import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../calibration/calibration_profile.dart';
import '../instrument/handpan_scale.dart';
import 'clock.dart';
import 'dsp.dart';
import 'note_input.dart';

final soundServiceProvider = Provider<SoundService>((ref) {
  final service = SoundService(
    scale: ref.watch(currentScaleProvider),
    input: ref.watch(noteInputProvider),
    referenceA4: () => ref.read(calibrationProvider)?.referenceA4 ?? 440,
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Plays example notes and metronome clicks with flutter_soloud.
///
/// Every sound mutes the note input while it plays, so the phone does not
/// hear itself, except the metronome's clicks (see [playClicks]).
class SoundService {
  SoundService({
    required this.scale,
    required this.input,
    required this.referenceA4,
  });

  static const _sampleRate = 44100.0;
  static const _noteLength = Duration(milliseconds: 1800);

  final HandpanScale scale;
  final NoteInput input;
  final double Function() referenceA4;

  final Map<int, Future<AudioSource>> _notes = {};
  AudioSource? _click;
  AudioSource? _accentClick;
  Future<bool>? _initializing;
  double? _loadedReference;

  Future<bool> _ensureInitialized() => _initializing ??= _init();

  Future<bool> _init() async {
    try {
      if (!SoLoud.instance.isInitialized) {
        await SoLoud.instance.init(channels: Channels.mono);
      }
      _click = await SoLoud.instance.loadMem(
        'click.wav',
        encodeWav(metronomeClick(accent: false), _sampleRate),
      );
      _accentClick = await SoLoud.instance.loadMem(
        'click_accent.wav',
        encodeWav(metronomeClick(accent: true), _sampleRate),
      );
      return true;
    } on Object catch (e) {
      debugPrint('Could not initialise sound: $e');
      _initializing = null;
      return false;
    }
  }

  Future<AudioSource?> _note(int index) async {
    if (index < 0 || index >= scale.length) return null;
    final reference = referenceA4();
    if (_loadedReference != reference) {
      final old = _notes.values.toList();
      _notes.clear();
      _loadedReference = reference;
      for (final source in old) {
        try {
          await SoLoud.instance.disposeSource(await source);
        } on Object catch (_) {}
      }
    }
    // Cache the future so overlapping calls share one load.
    return _notes[index] ??= _load(index, reference);
  }

  Future<AudioSource> _load(int index, double reference) {
    final frequency = scale[index].frequency * reference / 440;
    final samples = synthesizeNote(
      frequency,
      sampleRate: _sampleRate,
      length: (_noteLength.inMilliseconds * _sampleRate / 1000).round(),
      amplitude: 0.6,
      decaySeconds: 0.9,
    );
    // Fade out the tail to avoid a click at the end.
    final fade = (0.2 * _sampleRate).round();
    for (var i = 0; i < fade; i++) {
      samples[samples.length - 1 - i] *= i / fade;
    }
    return SoLoud.instance.loadMem(
      'note_$index.wav',
      encodeWav(samples, _sampleRate),
    );
  }

  /// Plays one note. Input is muted while the attack sounds.
  Future<void> playNote(int index) async {
    if (!await _ensureInitialized()) return;
    final source = await _note(index);
    if (source == null) return;
    input.muteFor(const Duration(milliseconds: 600));
    SoLoud.instance.play(source);
  }

  /// Plays notes one after the other and completes when done.
  Future<void> playSequence(
    List<int> notes, {
    Duration gap = const Duration(milliseconds: 550),
  }) async {
    if (!await _ensureInitialized()) return;
    input.muteFor(gap * notes.length + const Duration(milliseconds: 600));
    for (final note in notes) {
      // Taks (and rests) have no example sound.
      final source = note < 0 ? null : await _note(note);
      if (source != null) SoLoud.instance.play(source);
      await Future<void>.delayed(gap);
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  /// Plays a row of evenly spaced metronome clicks while the input keeps
  /// listening.
  ClickTrack playClicks({
    required int firstAtUs,
    required double intervalUs,
    required List<bool> accents,
  }) {
    final track = _SoundClickTrack(
      input: input,
      firstAtUs: firstAtUs,
      intervalUs: intervalUs,
      accents: accents,
    );
    unawaited(_startClicks(track));
    return track;
  }

  Future<void> _startClicks(_SoundClickTrack track) async {
    if (!await _ensureInitialized() || track.stopped) return;
    final plain = _click, accent = _accentClick;
    if (plain == null || accent == null) return;
    try {
      // Scheduling them together on the engine's own clock keeps them even:
      // played one at a time, each waits for the next output buffer, which
      // made them up to 80 ms uneven on a phone.
      final engineOffset =
          SoLoud.instance.getEngineTime().inMicroseconds - nowUs();
      track.start([
        for (final (i, isAccent) in track.accents.indexed)
          if (track.sentUs(i) > nowUs())
            SoLoud.instance.playScheduled(
              isAccent ? accent : plain,
              Duration(microseconds: track.sentUs(i) + engineOffset),
            ),
      ]);
    } on Object catch (e) {
      debugPrint('Could not play the metronome: $e');
    }
  }

  /// Initialise early (e.g. on the first user interaction on the web).
  Future<void> warmUp() => _ensureInitialized();

  void dispose() {
    for (final source in [?_click, ?_accentClick]) {
      unawaited(SoLoud.instance.disposeSource(source));
    }
    for (final source in _notes.values) {
      unawaited(source.then(SoLoud.instance.disposeSource, onError: (_) {}));
    }
  }
}

/// Metronome clicks that are playing or about to.
abstract interface class ClickTrack {
  /// How long after they were due the clicks are heard by the microphone:
  /// the delays of the speaker and the microphone together. Null until it has
  /// been measured, or when the microphone cannot hear them.
  int? get heardDelayUs;

  void stop();
}

class _SoundClickTrack implements ClickTrack {
  _SoundClickTrack({
    required this.input,
    required this.firstAtUs,
    required this.intervalUs,
    required this.accents,
  });

  final NoteInput input;
  final int firstAtUs;
  final double intervalUs;
  final List<bool> accents;

  final List<SoundHandle> _handles = [];
  final List<Timer> _timers = [];
  final List<int> _delays = [];
  bool stopped = false;

  /// Enough to be sure, and done within the count-in.
  static const _measured = 4;

  int sentUs(int i) => firstAtUs + (i * intervalUs).round();

  void start(List<SoundHandle> handles) {
    _handles.addAll(handles);
    input.filterClicks(
      untilUs:
          sentUs(accents.length - 1) + NoteInput.clickSearch.inMicroseconds,
    );
    for (var i = 0; i < math.min(_measured, accents.length); i++) {
      final sent = sentUs(i);
      // A bit later than the search window, for the microphone's buffer.
      final at = sent + NoteInput.clickSearch.inMicroseconds + 50000;
      _timers.add(
        Timer(Duration(microseconds: math.max(0, at - nowUs())), () {
          final heard = input.hearClick(
            sent,
            clickFrequency(accent: accents[i]),
          );
          if (audioLogging) {
            debugPrint(
              'rhythm: click $i heard after '
              '${heard == null ? '-' : (heard - sent) ~/ 1000} ms',
            );
          }
          if (heard != null) _delays.add(heard - sent);
        }),
      );
    }
  }

  @override
  int? get heardDelayUs {
    if (_delays.length < 2) return null;
    final sorted = [..._delays]..sort();
    // They are evenly spaced, so if they don't agree it was something else.
    if (sorted.last - sorted.first > 40000) return null;
    return sorted[sorted.length ~/ 2];
  }

  @override
  void stop() {
    if (stopped) return;
    stopped = true;
    for (final timer in _timers) {
      timer.cancel();
    }
    input.stopFilteringClicks();
    for (final handle in _handles) {
      unawaited(SoLoud.instance.stop(handle));
    }
  }
}

double clickFrequency({required bool accent}) => accent ? 2400 : 1600;

/// A short metronome click. It starts a little softly, so it stays clear of
/// the low frequencies the input listens to meanwhile (see
/// [NoteInput.filterClicks]).
Float64List metronomeClick({
  required bool accent,
  double sampleRate = SoundService._sampleRate,
}) {
  final frequency = clickFrequency(accent: accent);
  final n = (0.06 * sampleRate).round();
  final samples = Float64List(n);
  var peak = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    // Fades out completely at the end.
    final end = math.min(1.0, (n - 1 - i) / (0.01 * sampleRate));
    samples[i] =
        math.pow(1 - math.exp(-t / 0.004), 3) *
        math.exp(-t / 0.006) *
        end *
        math.sin(2 * math.pi * frequency * t);
    peak = math.max(peak, samples[i].abs());
  }
  final amplitude = accent ? 0.5 : 0.35;
  for (var i = 0; i < n; i++) {
    samples[i] *= amplitude / peak;
  }
  return samples;
}

/// Encodes mono samples (-1..1) as a 16 bit PCM WAV file.
Uint8List encodeWav(Float64List samples, double sampleRate) {
  final dataLength = samples.length * 2;
  final bytes = ByteData(44 + dataLength);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      bytes.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataLength, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sampleRate.round(), Endian.little);
  bytes.setUint32(28, sampleRate.round() * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  bytes.setUint32(40, dataLength, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    bytes.setInt16(44 + i * 2, v, Endian.little);
  }
  return bytes.buffer.asUint8List();
}
