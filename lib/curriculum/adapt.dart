import '../instrument/handpan_scale.dart';
import 'models.dart';

/// Adapts a curriculum written for [from] to a scale [to] that has the same
/// notes minus some of the highest ones (e.g. D Kurd 10 → D Kurd 9).
///
/// Missing notes are dropped from untimed exercises (runs simply end one
/// note earlier); exercises that would become degenerate that way (repeated
/// notes, a single note) are left out. In rhythms, songs and improvisation
/// rules they are replaced by the closest note, so timing, jumps and melody
/// contours stay intact.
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
        return song
            ? FindNote(
                replace(note),
                notation: e.notation,
                instruction: keep(true),
              )
            : null;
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
          if (_degenerate(notes, adapted)) return null;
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
        if (!song && _degenerate(notes, adapted)) return null;
        return EarTraining(adapted, instruction: keep(true));
      case Improvisation():
        // Replace rather than drop, so start/end notes stay allowed.
        final allowed = e.allowedNotes.map(replace).toSet();
        final changed =
            e.allowedNotes.any(missing) ||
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
      metronome: lesson.metronome,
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

/// The tone field of [scale] closest in pitch to [midi].
int _closest(int midi, HandpanScale scale) => scale.notes
    .skip(1)
    .reduce((a, b) => (b.midi - midi).abs() < (a.midi - midi).abs() ? b : a)
    .index;

/// Whether dropping notes turned [original] into something pointless: too
/// short, a single note, or repeats that were not there before.
bool _degenerate(List<int> original, List<int> adapted) {
  if (adapted.length < 2) return true;
  if (adapted.toSet().length < 2 && original.toSet().length >= 2) return true;
  int repeats(List<int> notes) => [
    for (var i = 1; i < notes.length; i++)
      if (notes[i] == notes[i - 1]) i,
  ].length;
  return repeats(adapted) > repeats(original);
}

bool _namesMissing(String text, HandpanScale from, HandpanScale to) {
  for (var i = to.length; i < from.length; i++) {
    if (text.contains(from[i].name)) return true;
  }
  return false;
}
