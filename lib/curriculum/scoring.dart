import 'models.dart';

/// Converts an accuracy (0..1) into 0..3 stars. 3 stars requires a perfect
/// run, 0 stars means the lesson failed.
int starsForAccuracy(double accuracy) {
  if (accuracy >= 1.0) return 3;
  if (accuracy >= 0.85) return 2;
  if (accuracy >= 0.6) return 1;
  return 0;
}

/// Running tally of a lesson.
class LessonScore {
  LessonScore(this.totalPrompts);

  final int totalPrompts;
  int correct = 0;
  int answered = 0;

  void record(bool isCorrect) {
    answered++;
    if (isCorrect) correct++;
  }

  void recordMany(int correctCount, int count) {
    answered += count;
    correct += correctCount;
  }

  double get accuracy => totalPrompts == 0 ? 1 : correct / totalPrompts;
  int get stars => starsForAccuracy(accuracy);
}

/// A detected hit, relative to the start of a rhythm exercise.
class TimedHit {
  const TimedHit({
    required this.timeMs,
    required this.note,
    required this.loudnessDb,
  });

  final double timeMs;
  final int note;
  final double loudnessDb;
}

class RhythmHitResult {
  const RhythmHitResult({
    required this.expected,
    required this.expectedMs,
    this.matched,
  });

  final RhythmHit expected;
  final double expectedMs;
  final TimedHit? matched;

  bool get hit => matched != null;
  double? get offsetMs => matched == null ? null : matched!.timeMs - expectedMs;
}

/// Matches detected hits to expected hits. Each expected hit takes the
/// closest unused detected hit with the right note inside the window.
List<RhythmHitResult> judgeRhythm(Rhythm rhythm, List<TimedHit> played) {
  final used = <int>{};
  final results = <RhythmHitResult>[];
  for (final expected in rhythm.hits) {
    final expectedMs = expected.beat * rhythm.msPerBeat;
    int? best;
    var bestDistance = double.infinity;
    for (var i = 0; i < played.length; i++) {
      if (used.contains(i)) continue;
      final p = played[i];
      if (p.note != expected.note) continue;
      final distance = (p.timeMs - expectedMs).abs();
      if (distance <= rhythm.windowMs && distance < bestDistance) {
        best = i;
        bestDistance = distance;
      }
    }
    if (best != null) used.add(best);
    results.add(
      RhythmHitResult(
        expected: expected,
        expectedMs: expectedMs,
        matched: best == null ? null : played[best],
      ),
    );
  }
  return results;
}

/// Returns, for each result, whether the dynamic was right. Accents must be
/// at least [accentDb] louder than the median of normal hits, ghost notes at
/// least [ghostDb] quieter. Missed hits are never correct.
List<bool> judgeDynamics(
  List<RhythmHitResult> results, {
  double accentDb = 3,
  double ghostDb = 6,
}) {
  final normals = [
    for (final r in results)
      if (r.hit && r.expected.dynamic == Dynamic.normal) r.matched!.loudnessDb,
  ]..sort();
  final hitLevels = [
    for (final r in results)
      if (r.hit) r.matched!.loudnessDb,
  ]..sort();
  final reference = normals.isNotEmpty
      ? normals[normals.length ~/ 2]
      : (hitLevels.isEmpty ? 0.0 : hitLevels[hitLevels.length ~/ 2]);
  return [
    for (final r in results)
      if (!r.hit)
        false
      else
        switch (r.expected.dynamic) {
          Dynamic.normal => true,
          Dynamic.accent => r.matched!.loudnessDb >= reference + accentDb,
          Dynamic.ghost => r.matched!.loudnessDb <= reference - ghostDb,
        },
  ];
}

/// Result of an improvisation: one bool per rule (allowed notes, start, end).
List<bool> judgeImprovisation(Improvisation exercise, List<int> played) {
  return [
    played.isNotEmpty && played.every(exercise.allowedNotes.contains),
    if (exercise.startOn != null)
      played.isNotEmpty && played.first == exercise.startOn,
    if (exercise.endOn != null)
      played.isNotEmpty && played.last == exercise.endOn,
  ];
}
