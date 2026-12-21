import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/curriculum/dsl.dart';
import 'package:open_handpan/curriculum/models.dart';
import 'package:open_handpan/curriculum/scoring.dart';

void main() {
  group('starsForAccuracy', () {
    test('3 stars only for a perfect run', () {
      expect(starsForAccuracy(1), 3);
      expect(starsForAccuracy(0.999), 2);
    });
    test('tiers', () {
      expect(starsForAccuracy(0.85), 2);
      expect(starsForAccuracy(0.84), 1);
      expect(starsForAccuracy(0.6), 1);
      expect(starsForAccuracy(0.59), 0);
    });
  });

  group('judgeRhythm', () {
    final r = rhythm('0 4 5 6', bpm: 60, windowMs: 100);

    test('hits inside the window count', () {
      final results = judgeRhythm(r, const [
        TimedHit(timeMs: 20, note: 0, loudnessDb: -20),
        TimedHit(timeMs: 1090, note: 4, loudnessDb: -20),
        TimedHit(timeMs: 1950, note: 5, loudnessDb: -20),
        TimedHit(timeMs: 3000, note: 6, loudnessDb: -20),
      ]);
      expect(results.map((r) => r.hit), [true, true, true, true]);
      expect(results[1].offsetMs, 90);
    });

    test('late, early and wrong notes are misses', () {
      final results = judgeRhythm(r, const [
        TimedHit(timeMs: 150, note: 0, loudnessDb: -20),
        TimedHit(timeMs: 1000, note: 5, loudnessDb: -20),
        TimedHit(timeMs: 1880, note: 5, loudnessDb: -20),
      ]);
      expect(results.map((r) => r.hit), [false, false, false, false]);
    });

    test('a played hit is only used once', () {
      final doubles = rhythm('4:1/2 4:1/2', bpm: 60, windowMs: 300);
      final results = judgeRhythm(doubles, const [
        TimedHit(timeMs: 250, note: 4, loudnessDb: -20),
      ]);
      expect(results.where((r) => r.hit).length, 1);
    });

    test('fast repeats are matched in order, not greedily', () {
      final doubles = rhythm('3:1/4 3', bpm: 120, windowMs: 120);
      final results = judgeRhythm(doubles, const [
        TimedHit(timeMs: -90, note: 3, loudnessDb: -20),
        TimedHit(timeMs: 20, note: 3, loudnessDb: -20),
      ]);
      expect(results.map((r) => r.hit), [true, true]);
      expect(results[0].offsetMs, -90);
    });
  });

  test('judgeDynamics compares against normal hits', () {
    final r = rhythm('0! 4 5? 6', bpm: 60);
    final results = judgeRhythm(r, const [
      TimedHit(timeMs: 0, note: 0, loudnessDb: -10),
      TimedHit(timeMs: 1000, note: 4, loudnessDb: -20),
      TimedHit(timeMs: 2000, note: 5, loudnessDb: -30),
      TimedHit(timeMs: 3000, note: 6, loudnessDb: -20),
    ]);
    expect(judgeDynamics(results), [true, true, true, true]);
    final flat = judgeRhythm(r, const [
      TimedHit(timeMs: 0, note: 0, loudnessDb: -20),
      TimedHit(timeMs: 1000, note: 4, loudnessDb: -20),
      TimedHit(timeMs: 2000, note: 5, loudnessDb: -20),
      TimedHit(timeMs: 3000, note: 6, loudnessDb: -20),
    ]);
    expect(judgeDynamics(flat), [false, true, false, true]);
  });

  test('judgeImprovisation checks every rule', () {
    const exercise = Improvisation(
      allowedNotes: {0, 1, 2, 3},
      noteCount: 4,
      startOn: 1,
      endOn: 0,
    );
    expect(judgeImprovisation(exercise, [1, 2, 3, 0]), [true, true, true]);
    expect(judgeImprovisation(exercise, [2, 5, 3, 1]), [false, false, false]);
  });

  test('LessonScore', () {
    final score = LessonScore(10)
      ..recordMany(9, 9)
      ..record(false);
    expect(score.accuracy, 0.9);
    expect(score.stars, 2);
  });
}
