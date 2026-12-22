import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/dsp.dart';
import 'package:open_handpan/calibration/ring_check.dart';
import 'package:open_handpan/instrument/scales/d_kurd.dart';

const sr = 44100.0;
final length = ringCheckLength(sr);

Float64List noise(int seed, {double amp = 0.002}) {
  final random = math.Random(seed);
  return Float64List.fromList([
    for (var i = 0; i < length; i++) (random.nextDouble() * 2 - 1) * amp,
  ]);
}

/// A voice-like harmonic tone whose pitch glides, as in speech.
Float64List voice(double from, double to, {double seconds = 1}) {
  final out = noise(2);
  var phase = 0.0;
  for (var i = 0; i < length; i++) {
    final t = i / sr;
    if (t > seconds) break;
    final f = from + (to - from) * t / seconds;
    phase += 2 * math.pi * f / sr;
    for (var h = 1; h <= 6; h++) {
      out[i] += 0.1 / h * math.sin(h * phase);
    }
  }
  return out;
}

void main() {
  test('struck notes ring', () {
    for (final note in dKurd10.notes) {
      final signal = noise(1)
        ..setAll(
          0,
          synthesizeNote(
            note.frequency,
            sampleRate: sr,
            length: length,
          ).map((v) => v),
        );
      final check = checkRinging(signal, note.frequency, sr);
      expect(check.rings, isTrue, reason: '${note.name}: $check');
    }
  });

  test('typing does not ring', () {
    final random = math.Random(3);
    final signal = noise(1);
    for (final t in [0.0, 0.15, 0.3, 0.42, 0.6]) {
      final offset = (t * sr).round();
      for (var i = 0; i < 0.05 * sr && offset + i < length; i++) {
        final s = i / sr;
        signal[offset + i] +=
            0.3 * (random.nextDouble() * 2 - 1) * math.exp(-s / 0.004) +
            0.2 * math.sin(2 * math.pi * 220 * s) * math.exp(-s / 0.02);
      }
    }
    expect(checkRinging(signal, 220, sr).rings, isFalse);
  });

  test('speech does not ring, even at the right pitch', () {
    // A syllable gliding across A3.
    expect(checkRinging(voice(205, 235), 220, sr).rings, isFalse);
    // A short syllable at a steady pitch.
    expect(checkRinging(voice(220, 220, seconds: 0.2), 220, sr).rings, isFalse);
  });
}
