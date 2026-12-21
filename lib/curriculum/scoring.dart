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

/// Matches detected hits to expected hits one-to-one, keeping both in time
/// order: as many expected hits as possible get a detected hit with the right
/// note inside the window, and among those matchings the one closest in time
/// wins.
List<RhythmHitResult> judgeRhythm(Rhythm rhythm, List<TimedHit> played) {
  final expected = rhythm.hits;
  final expectedMs = [for (final h in expected) h.beat * rhythm.msPerBeat];
  final order = List.generate(played.length, (i) => i)
    ..sort((a, b) => played[a].timeMs.compareTo(played[b].timeMs));
  final n = expected.length, m = order.length;
  // best[i][j]: (matches, -distance) using expected[i..] and played[j..].
  final matches = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  final distance = List.generate(n + 1, (_) => List.filled(m + 1, 0.0));
  bool better(int c1, double d1, int c2, double d2) =>
      c1 > c2 || (c1 == c2 && d1 < d2);
  double? cost(int i, int j) {
    final p = played[order[j]];
    if (p.note != expected[i].note) return null;
    final d = (p.timeMs - expectedMs[i]).abs();
    return d <= rhythm.windowMs ? d : null;
  }

  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      // Skip the expected hit or the played one.
      var c = matches[i + 1][j], d = distance[i + 1][j];
      if (better(matches[i][j + 1], distance[i][j + 1], c, d)) {
        c = matches[i][j + 1];
        d = distance[i][j + 1];
      }
      final pair = cost(i, j);
      if (pair != null &&
          better(
            matches[i + 1][j + 1] + 1,
            distance[i + 1][j + 1] + pair,
            c,
            d,
          )) {
        c = matches[i + 1][j + 1] + 1;
        d = distance[i + 1][j + 1] + pair;
      }
      matches[i][j] = c;
      distance[i][j] = d;
    }
  }
  final matched = List<TimedHit?>.filled(n, null);
  var i = 0, j = 0;
  while (i < n && j < m) {
    final pair = cost(i, j);
    if (pair != null &&
        matches[i][j] == matches[i + 1][j + 1] + 1 &&
        distance[i][j] == distance[i + 1][j + 1] + pair) {
      matched[i] = played[order[j]];
      i++;
      j++;
    } else if (matches[i][j] == matches[i + 1][j] &&
        distance[i][j] == distance[i + 1][j]) {
      i++;
    } else {
      j++;
    }
  }
  return [
    for (var k = 0; k < n; k++)
      RhythmHitResult(
        expected: expected[k],
        expectedMs: expectedMs[k],
        matched: matched[k],
      ),
  ];
}

/// Returns, for each result, whether the dynamic was right. Accents must be
/// at least [accentDb] louder than the median of normal hits, ghost notes at
/// least [ghostDb] quieter. Missed hits are never correct. If no normal hit
/// was matched there is no reference and every matched hit counts.
List<bool> judgeDynamics(
  List<RhythmHitResult> results, {
  double accentDb = 3,
  double ghostDb = 6,
}) {
  final normals = [
    for (final r in results)
      if (r.hit && r.expected.dynamic == Dynamic.normal) r.matched!.loudnessDb,
  ]..sort();
  // Without normal hits to compare with, only timing and notes count.
  final reference = normals.isEmpty ? null : normals[normals.length ~/ 2];
  return [
    for (final r in results)
      if (!r.hit)
        false
      else if (reference == null)
        true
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
