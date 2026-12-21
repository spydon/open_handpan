import '../instrument/handpan_scale.dart';
import 'models.dart';

/// Adapts a curriculum written for [from] to a scale [to] that has the same
/// notes minus some of the highest ones (e.g. D Kurd 10 → D Kurd 9).
///
/// Missing notes are dropped from untimed exercises (runs simply end one
/// note earlier). In rhythms and songs they are replaced by the same pitch
/// class in another octave (or the closest note), so timing and melodies
/// stay intact.
Curriculum adaptCurriculum(
  Curriculum curriculum, {
  required HandpanScale from,
  required HandpanScale to,
}) {
  if (to.length >= from.length) return curriculum;
  final replacement = {
    for (var i = to.length; i < from.length; i++) i: _closest(from[i].midi, to),
  };
  bool missing(int n) => n >= to.length;
  int replace(int n) => missing(n) ? replacement[n]! : n;

  Exercise? adaptExercise(Exercise e, {required bool song}) {
    final instruction = e.instruction;
    // Instructions may name a note that is not there (e.g. "C4 to C5").
    String? keep(bool changed) =>
        changed && instruction != null && _namesMissing(instruction, from, to)
        ? null
        : instruction;
    switch (e) {
      case FindNote(:final note):
        if (!missing(note)) return e;
        return null;
      case PlaySequence(:final notes, :final hands):
        if (!notes.any(missing)) return e;
        final List<int> adapted;
        List<Hand>? adaptedHands;
        if (song) {
          adapted = notes.map(replace).toList();
          adaptedHands = hands;
        } else {
          adapted = [];
          adaptedHands = hands == null ? null : [];
          for (var i = 0; i < notes.length; i++) {
            if (missing(notes[i])) continue;
            adapted.add(notes[i]);
            if (hands != null && i < hands.length) adaptedHands!.add(hands[i]);
          }
          if (adapted.isEmpty) return null;
        }
        return PlaySequence(
          adapted,
          instruction: keep(true),
          notation: e.notation,
          hidden: e.hidden,
          previewMs: e.previewMs,
          hands: adaptedHands,
        );
      case Rhythm(:final hits):
        if (!hits.any((h) => missing(h.note))) return e;
        return Rhythm(
          bpm: e.bpm,
          hits: [
            for (final h in hits)
              RhythmHit(
                h.beat,
                h.note == tak ? tak : replace(h.note),
                dynamic: h.dynamic,
                hand: h.hand,
              ),
          ],
          beatsPerBar: e.beatsPerBar,
          beatUnit: e.beatUnit,
          countInBeats: e.countInBeats,
          windowMs: e.windowMs,
          scoreDynamics: e.scoreDynamics,
          instruction: keep(true),
          notation: e.notation,
        );
      case EarTraining(:final notes):
        if (!notes.any(missing)) return e;
        final adapted = song
            ? notes.map(replace).toList()
            : notes.where((n) => !missing(n)).toList();
        if (adapted.isEmpty) return null;
        return EarTraining(adapted, instruction: keep(true));
      case Improvisation():
        final allowed = e.allowedNotes.where((n) => !missing(n)).toSet();
        final changed =
            allowed.length != e.allowedNotes.length ||
            missing(e.startOn ?? 0) ||
            missing(e.endOn ?? 0);
        if (!changed) return e;
        return Improvisation(
          allowedNotes: allowed,
          noteCount: e.noteCount,
          startOn: e.startOn == null ? null : replace(e.startOn!),
          endOn: e.endOn == null ? null : replace(e.endOn!),
          instruction: keep(true),
        );
    }
  }

  Lesson adaptLesson(Lesson lesson, {required bool song}) {
    final exercises = [
      for (final e in lesson.exercises) ?adaptExercise(e, song: song),
    ];
    return Lesson(
      id: lesson.id,
      title: lesson.title,
      // Never leave a lesson empty; fall back to replacing notes.
      exercises: exercises.isNotEmpty
          ? exercises
          : [for (final e in lesson.exercises) ?adaptExercise(e, song: true)],
      isCheckpoint: lesson.isCheckpoint,
    );
  }

  return Curriculum(
    scaleId: to.id,
    units: [
      for (final unit in curriculum.units)
        Unit(
          id: unit.id,
          title: unit.title,
          sections: [
            for (final section in unit.sections)
              Section(
                id: section.id,
                title: section.title,
                description: section.description,
                isSong: section.isSong,
                lessons: [
                  for (final lesson in section.lessons)
                    adaptLesson(lesson, song: section.isSong),
                ],
              ),
          ],
        ),
    ],
  );
}

/// The note of [scale] closest to [midi], preferring the same pitch class.
int _closest(int midi, HandpanScale scale) {
  int distance(HandpanNote n) {
    final semitones = (n.midi - midi).abs();
    return semitones % 12 == 0 ? semitones ~/ 12 : 100 + semitones;
  }

  return scale.notes.reduce((a, b) => distance(b) < distance(a) ? b : a).index;
}

bool _namesMissing(String text, HandpanScale from, HandpanScale to) {
  for (var i = to.length; i < from.length; i++) {
    if (text.contains(from[i].name)) return true;
  }
  return false;
}
