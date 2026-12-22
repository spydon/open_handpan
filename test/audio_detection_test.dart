import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/dsp.dart';
import 'package:open_handpan/audio/note_classifier.dart';
import 'package:open_handpan/audio/onset_analyzer.dart';
import 'package:open_handpan/curriculum/models.dart' show tak;
import 'package:open_handpan/instrument/scales/d_kurd.dart';

const sr = 44100.0;

/// Mixes notes `(note, startSeconds, amplitude)` and taks into a signal with
/// a little background noise.
Float64List render(
  List<(int note, double start, double amp)> notes, {
  double seconds = 3,
  List<double> taks = const [],
  List<(double, double)> partials = handpanPartials,
  double detuneCents = 0,
  int seed = 1,
}) {
  final random = math.Random(seed);
  final out = Float64List((seconds * sr).round());
  for (var i = 0; i < out.length; i++) {
    out[i] = (random.nextDouble() * 2 - 1) * 0.0005;
  }
  for (final (note, start, amp) in notes) {
    final freq = dKurd10[note].frequency * math.pow(2, detuneCents / 1200);
    final offset = (start * sr).round();
    final tone = synthesizeNote(
      freq,
      sampleRate: sr,
      length: out.length - offset,
      amplitude: amp,
      partials: partials,
    );
    for (var i = 0; i < tone.length; i++) {
      out[offset + i] += tone[i];
    }
  }
  for (final start in taks) {
    final offset = (start * sr).round();
    final n = (0.04 * sr).round();
    for (var i = 0; i < n && offset + i < out.length; i++) {
      out[offset + i] +=
          (random.nextDouble() * 2 - 1) * 0.3 * math.exp(-i / (0.008 * sr));
    }
  }
  return out;
}

List<(int?, double)> detect(Float64List signal, {int chunk = 1024}) {
  final analyzer = OnsetAnalyzer(sampleRate: sr);
  final classifier = NoteClassifier(scale: dKurd10, sampleRate: sr);
  final analyses = <OnsetAnalysis>[];
  for (var i = 0; i < signal.length; i += chunk) {
    analyses.addAll(
      analyzer.addSamples(
        Float64List.sublistView(signal, i, math.min(i + chunk, signal.length)),
      ),
    );
  }
  analyses.addAll(analyzer.flush());
  return [
    for (final a in analyses) (classifier.classify(a).note, a.sampleIndex / sr),
  ];
}

List<(Classification, double)> detectDetailed(Float64List signal) {
  final analyzer = OnsetAnalyzer(sampleRate: sr);
  final classifier = NoteClassifier(scale: dKurd10, sampleRate: sr);
  final analyses = <OnsetAnalysis>[];
  for (var i = 0; i < signal.length; i += 1024) {
    analyses.addAll(
      analyzer.addSamples(
        Float64List.sublistView(signal, i, math.min(i + 1024, signal.length)),
      ),
    );
  }
  analyses.addAll(analyzer.flush());
  return [
    for (final a in analyses) (classifier.classify(a), a.sampleIndex / sr),
  ];
}

void main() {
  test('detects every single note of the scale', () {
    for (var note = 0; note < dKurd10.length; note++) {
      final result = detect(render([(note, 0.5, 0.5)], seconds: 1.5));
      expect(result.map((r) => r.$1), [note], reason: 'note $note');
      expect(result.single.$2, closeTo(0.5, 0.015));
    }
  });

  test('distinguishes octave related notes while others ring', () {
    final notes = [0, 4, 1, 8, 9, 3, 0, 5];
    final result = detect(
      render([
        for (var i = 0; i < notes.length; i++) (notes[i], 0.3 + i * 0.35, 0.4),
      ], seconds: 4),
    );
    expect(result.map((r) => r.$1), notes);
  });

  test('handles fast doubles and rolls', () {
    final notes = [2, 2, 3, 3, 4, 5, 6, 7];
    final result = detect(
      render([
        for (var i = 0; i < notes.length; i++) (notes[i], 0.3 + i * 0.16, 0.4),
      ], seconds: 2.5),
    );
    expect(result.map((r) => r.$1), notes);
  });

  test('is robust to a weak fundamental and detuning (432 Hz)', () {
    for (var note = 0; note < dKurd10.length; note++) {
      final result = detect(
        render(
          [(note, 0.5, 0.5)],
          seconds: 1.5,
          partials: const [(1, 0.5), (2, 1.0), (3, 0.5)],
          detuneCents: -32,
        ),
      );
      expect(result.map((r) => r.$1), [note], reason: 'note $note');
    }
  });

  test('detects quiet ghost notes between accents', () {
    final result = detect(
      render([
        (0, 0.3, 0.5),
        (3, 0.55, 0.06),
        (5, 0.8, 0.5),
        (4, 1.05, 0.06),
        (0, 1.3, 0.5),
      ], seconds: 2.2),
    );
    expect(result.map((r) => r.$1), [0, 3, 5, 4, 0]);
  });

  test('detects taks between notes', () {
    final result = detect(
      render([(0, 0.3, 0.4), (5, 1.3, 0.4)], taks: [0.8, 1.8], seconds: 2.6),
    );
    expect(result.map((r) => r.$1), [0, tak, 5, tak]);
  });

  test('random melodies are detected reliably', () {
    final random = math.Random(42);
    var correct = 0, total = 0;
    for (var run = 0; run < 8; run++) {
      final notes = [for (var i = 0; i < 16; i++) random.nextInt(10)];
      final signal = render(
        [
          for (var i = 0; i < notes.length; i++)
            (notes[i], 0.3 + i * 0.25, 0.2 + random.nextDouble() * 0.3),
        ],
        seconds: 0.8 + notes.length * 0.25,
        seed: run,
      );
      final detected = detectDetailed(signal);
      for (var i = 0; i < notes.length; i++) {
        total++;
        final at = 0.3 + i * 0.25;
        final hit = detected.where((d) => (d.$2 - at).abs() < 0.03);
        if (hit.isEmpty) continue;
        if (matchesExpected(
          hit.first.$1,
          notes[i],
          previousExpected: i > 0 ? notes[i - 1] : null,
        )) {
          correct++;
        }
      }
    }
    expect(correct / total, greaterThanOrEqualTo(0.97));
  });

  test('ignores clicks such as typing, even when they ring briefly', () {
    final random = math.Random(4);
    for (final (ping, decay) in [
      (147.0, 0.01),
      (220.0, 0.03),
      (440.0, 0.02),
      (294.0, 0.06),
    ]) {
      final out = render([], seconds: 2.5);
      // Keys at a typing pace, some in quick succession.
      for (final t in [0.3, 0.42, 0.7, 1.0, 1.08, 1.5, 1.9]) {
        final offset = (t * sr).round();
        for (var i = 0; i < 0.1 * sr; i++) {
          final s = i / sr;
          out[offset + i] +=
              0.2 * (random.nextDouble() * 2 - 1) * math.exp(-s / 0.004) +
              0.12 * math.sin(2 * math.pi * ping * s) * math.exp(-s / decay);
        }
      }
      final notes = detect(out).map((r) => r.$1).where((n) => n != null);
      expect(notes.where((n) => n! >= 0), isEmpty, reason: 'ping $ping Hz');
    }
  });

  test('ignores background noise', () {
    expect(detect(render([], seconds: 2)), isEmpty);
  });
}
