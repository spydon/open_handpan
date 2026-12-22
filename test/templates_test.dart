import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/dsp.dart';
import 'package:open_handpan/audio/note_classifier.dart';
import 'package:open_handpan/calibration/calibration_controller.dart';
import 'package:open_handpan/calibration/calibration_profile.dart';
import 'package:open_handpan/instrument/scales/d_kurd.dart';

import 'package:open_handpan/audio/onset_analyzer.dart';

import 'audio_detection_test.dart' show render, sr;

void main() {
  test('templates of struck notes have most energy on their partials', () {
    for (var note = 0; note < dKurd10.length; note++) {
      final signal = render([(note, 0.5, 0.4)], seconds: 1.5);
      final template = strikeTemplate(signal, (0.5 * sr).round(), sr)!;
      expect(
        partialShare(template, dKurd10[note].frequency),
        greaterThan(0.8),
        reason: dKurd10[note].name,
      );
    }
  });

  test('a noisy recorded template does not attract other notes', () {
    // Room rumble: a few low tones and noise, starting with a knock.
    Float64List rumble(int seed) {
      final random = math.Random(seed);
      final out = Float64List((1.5 * sr).round());
      for (var i = (0.5 * sr).round(); i < out.length; i++) {
        final t = i / sr;
        out[i] =
            0.03 * math.sin(2 * math.pi * 120 * t) +
            0.03 * math.sin(2 * math.pi * 175 * t) +
            0.02 * math.sin(2 * math.pi * 220 * t) +
            0.01 * (random.nextDouble() * 2 - 1);
      }
      return out;
    }

    // The ding recorded over that rumble, like on a phone where the ding
    // then matched strikes on its octave (D4).
    final ding = rumble(1);
    final quietDing = render([(0, 0.5, 0.01)], seconds: 1.5);
    for (var i = 0; i < ding.length; i++) {
      ding[i] += quietDing[i];
    }
    final noisy = strikeTemplate(ding, (0.5 * sr).round(), sr)!;
    expect(
      partialShare(noisy, dKurd10[0].frequency),
      lessThan(minTemplatePartialShare),
    );
    final classifier = NoteClassifier(
      scale: dKurd10,
      sampleRate: sr,
      calibration: CalibrationProfile(
        scaleId: dKurd10.id,
        centsOffsets: List.filled(10, 0),
        templates: [noisy, ...List.filled(9, null)],
        templateWindow: 8192,
        sampleRate: sr,
      ),
    );
    // A soft D4 in the same rumble.
    final signal = rumble(2);
    final d4 = render([(4, 0.5, 0.15)], seconds: 1.5);
    for (var i = 0; i < signal.length; i++) {
      signal[i] += d4[i];
    }
    final analyzer = OnsetAnalyzer(sampleRate: sr);
    final analyses = [...analyzer.addSamples(signal), ...analyzer.flush()];
    expect(classifier.classify(analyses.first).note, 4);
  });

  test('several strikes of a note are combined into one capture', () {
    // Three strikes of D4, each over different room noise.
    final strikes = [
      for (final seed in [1, 2, 3])
        () {
          final signal = render([(4, 0.5, 0.15)], seconds: 1.5, seed: seed);
          final random = math.Random(seed);
          for (var i = (0.5 * sr).round(); i < signal.length; i++) {
            signal[i] +=
                0.03 * math.sin(2 * math.pi * (100 + 40 * seed) * i / sr) +
                0.01 * (random.nextDouble() * 2 - 1);
          }
          return NoteCapture(
            cents: seed * 2.0,
            template: strikeTemplate(signal, (0.5 * sr).round(), sr),
            frequency: 290 + seed.toDouble(),
          );
        }(),
    ];
    final combined = combineStrikes(strikes)!;
    expect(combined.cents, 4);
    expect(combined.frequency, 292);
    final f = dKurd10[4].frequency;
    final single = [for (final s in strikes) partialShare(s.template!, f)];
    // One strike over more noise no longer decides the template alone.
    expect(
      partialShare(combined.template!, f),
      greaterThan(single.reduce(math.min)),
    );
    expect(combineStrikes([]), isNull);
  });
}
