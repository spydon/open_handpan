import '../curriculum/dsl.dart';
import '../curriculum/models.dart';
import '../progress/mistake_stats.dart';

/// Builds a practice lesson from the player's weakest notes and
/// transitions. Returns null when there is not enough history yet.
Lesson? buildPracticeLesson(
  MistakeStats stats, {
  required int seed,
  required int noteCount,
  String title = 'Practice',
}) {
  bool valid(int n) => n >= 0 && n < noteCount;
  final weakNotes = stats.weakestNotes().where(valid).take(4).toList();
  if (weakNotes.length < 2) return null;
  final weakTransitions = stats
      .weakestTransitions()
      .where((t) => valid(t.$1) && valid(t.$2))
      .take(4)
      .toList();

  final exercises = <Exercise>[
    ...findNotes(weakNotes, count: 6, seed: seed),
    for (final (from, to) in weakTransitions)
      PlaySequence([from, to, from, to]),
    PlaySequence([...weakNotes, ...weakNotes.reversed]),
    rhythm([for (final n in weakNotes) '$n'].join(' '), bpm: 70, repeat: 2),
  ];
  return Lesson(
    id: 'practice',
    title: title,
    exercises: shuffled(exercises.take(exercises.length - 1).toList(), seed)
      ..add(exercises.last),
  );
}
