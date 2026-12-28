/// Curriculum data model.
///
/// Notes are always referred to by scale index (0 = ding, 1..n = tone fields
/// from low to high) so content can be reused for other handpan scales.
library;

/// The note value used for percussive shell hits ("taks").
const int tak = -1;

enum Notation {
  /// Highlight the notes on the handpan diagram and show them in handpan tab
  /// notation (field numbers). Staff notation is only taught later.
  tab,

  /// Only highlight on the handpan diagram.
  diagram,

  /// Only show staff notation (sight-reading).
  staff,
}

enum Dynamic { normal, accent, ghost }

enum Hand { left, right }

class Curriculum {
  const Curriculum({required this.scaleId, required this.units});

  final String scaleId;
  final List<Unit> units;

  List<Section> get sections => [for (final u in units) ...u.sections];

  Iterable<Lesson> get lessons sync* {
    for (final s in sections) {
      yield* s.lessons;
    }
  }

  Lesson? lessonById(String id) {
    for (final lesson in lessons) {
      if (lesson.id == id) return lesson;
    }
    return null;
  }

  Section? sectionOfLesson(String lessonId) {
    for (final s in sections) {
      if (s.lessons.any((l) => l.id == lessonId)) return s;
    }
    return null;
  }
}

class Unit {
  const Unit({required this.id, required this.title, required this.sections});

  final String id;
  final String title;
  final List<Section> sections;
}

class Section {
  Section({
    required this.id,
    required this.title,
    required this.description,
    required this.lessons,
    this.isSong = false,
  }) : assert(lessons.isNotEmpty),
       assert(lessons.last.isCheckpoint, 'A section must end in a checkpoint');

  final String id;
  final String title;
  final String description;
  final List<Lesson> lessons;
  final bool isSong;

  Lesson get checkpoint => lessons.last;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.exercises,
    this.isCheckpoint = false,
    this.metronome = false,
  });

  final String id;
  final String title;
  final List<Exercise> exercises;
  final bool isCheckpoint;

  /// Whether the metronome keeps clicking during the lesson's rhythms. If
  /// not, it only counts them in.
  final bool metronome;

  int get promptCount => exercises.fold(0, (sum, e) => sum + e.promptCount);
}

sealed class Exercise {
  const Exercise({this.instruction, this.notation = Notation.tab});

  /// Optional custom instruction shown above the exercise.
  final String? instruction;
  final Notation notation;

  /// How many scored prompts this exercise contains.
  int get promptCount;
}

/// Strike a single note.
class FindNote extends Exercise {
  const FindNote(this.note, {super.instruction, super.notation});

  final int note;

  @override
  int get promptCount => 1;
}

/// Play notes in order, without timing. Each note is a prompt that is correct
/// if it was hit on the first attempt.
class PlaySequence extends Exercise {
  const PlaySequence(
    this.notes, {
    super.instruction,
    super.notation,
    this.hidden = false,
    this.previewMs = 0,
    this.hands,
  });

  final List<int> notes;

  /// Memory mode: the notes are shown for [previewMs] and then hidden.
  final bool hidden;
  final int previewMs;

  /// Optional hand guidance (not scored, the mic cannot see hands).
  final List<Hand>? hands;

  @override
  int get promptCount => notes.length;
}

class RhythmHit {
  const RhythmHit(
    this.beat,
    this.note, {
    this.dynamic = Dynamic.normal,
    this.hand,
  });

  /// Position in beats from the start of the pattern (after count-in).
  final double beat;

  /// Scale index or [tak].
  final int note;
  final Dynamic dynamic;
  final Hand? hand;
}

/// Play along to a (visual) metronome. Each hit is a prompt that is correct
/// if the right note was hit within the timing window (and with the right
/// dynamic when [scoreDynamics] is true).
class Rhythm extends Exercise {
  const Rhythm({
    required this.bpm,
    required this.hits,
    this.beatsPerBar = 4,
    this.beatUnit = 4,
    this.countInBeats = 4,
    this.windowMs = 120,
    this.scoreDynamics = false,
    super.instruction,
    super.notation,
  });

  final int bpm;
  final List<RhythmHit> hits;
  final int beatsPerBar;
  final int beatUnit;
  final int countInBeats;
  final int windowMs;
  final bool scoreDynamics;

  double get msPerBeat => 60000 / bpm;

  double get lengthInBeats {
    if (hits.isEmpty) return beatsPerBar.toDouble();
    final last = hits.map((h) => h.beat).reduce((a, b) => a > b ? a : b);
    return ((last / beatsPerBar).floor() + 1) * beatsPerBar.toDouble();
  }

  @override
  int get promptCount => hits.length;
}

/// The phone plays notes, the player repeats them by ear.
class EarTraining extends Exercise {
  const EarTraining(this.notes, {super.instruction})
    : super(notation: Notation.diagram);

  final List<int> notes;

  @override
  int get promptCount => notes.length;
}

/// Free play within rules. Scored as one prompt per rule.
class Improvisation extends Exercise {
  const Improvisation({
    required this.allowedNotes,
    required this.noteCount,
    this.startOn,
    this.endOn,
    super.instruction,
  }) : super(notation: Notation.diagram);

  final Set<int> allowedNotes;

  /// How many notes the improvisation should be.
  final int noteCount;
  final int? startOn;
  final int? endOn;

  /// Rules: only allowed notes, (start), (end).
  @override
  int get promptCount =>
      1 + (startOn != null ? 1 : 0) + (endOn != null ? 1 : 0);
}
