import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../calibration/calibration_profile.dart';
import '../instrument/handpan_scale.dart';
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
/// hear itself, except the metronome's ticks (see [metronomeTick]).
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
  AudioSource? _tick;
  AudioSource? _accentTick;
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
        encodeWav(_clickSamples(1600, 0.35), _sampleRate),
      );
      _accentClick = await SoLoud.instance.loadMem(
        'click_accent.wav',
        encodeWav(_clickSamples(2400, 0.5), _sampleRate),
      );
      _tick = await SoLoud.instance.loadMem(
        'tick.wav',
        encodeWav(metronomeTick(accent: false), _sampleRate),
      );
      _accentTick = await SoLoud.instance.loadMem(
        'tick_accent.wav',
        encodeWav(metronomeTick(accent: true), _sampleRate),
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

  Float64List _clickSamples(double frequency, double amplitude) {
    final n = (0.03 * _sampleRate).round();
    return Float64List.fromList([
      for (var i = 0; i < n; i++)
        amplitude *
            math.exp(-i / (0.006 * _sampleRate)) *
            math.sin(2 * math.pi * frequency * i / _sampleRate),
    ]);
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

  /// Plays a metronome click. When the player strikes along with it, pass
  /// [listening] to keep the input open and play a [metronomeTick] instead.
  Future<void> click({bool accent = false, bool listening = false}) async {
    if (!await _ensureInitialized()) return;
    final source = listening
        ? (accent ? _accentTick : _tick)
        : (accent ? _accentClick : _click);
    if (source == null) return;
    if (listening) {
      input.filterTicks();
    } else {
      input.muteFor(const Duration(milliseconds: 150));
    }
    SoLoud.instance.play(source);
  }

  /// Initialise early (e.g. on the first user interaction on the web).
  Future<void> warmUp() => _ensureInitialized();

  void dispose() {
    for (final source in [?_click, ?_accentClick, ?_tick, ?_accentTick]) {
      unawaited(SoLoud.instance.disposeSource(source));
    }
    for (final source in _notes.values) {
      unawaited(source.then(SoLoud.instance.disposeSource, onError: (_) {}));
    }
  }
}

/// A metronome tick that can sound while the microphone listens.
///
/// It lies above the frequencies the onset detector looks at (up to 5 kHz),
/// and fades in and out smoothly so it does not spill into them: strikes at
/// the same moment are still heard, and the tick itself is not. See also
/// [NoteInput.filterTicks].
Float64List metronomeTick({
  required bool accent,
  double sampleRate = SoundService._sampleRate,
}) {
  final frequency = accent ? 8000 : 6500;
  final amplitude = accent ? 0.8 : 0.5;
  final n = (0.03 * sampleRate).round();
  return Float64List.fromList([
    for (var i = 0; i < n; i++)
      amplitude *
          math.pow(math.sin(math.pi * i / (n - 1)), 4) *
          math.sin(2 * math.pi * frequency * i / sampleRate),
  ]);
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
