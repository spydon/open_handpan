import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../audio/clock.dart';
import '../../audio/note_classifier.dart' show Judgement;
import '../../audio/note_input.dart';
import '../../audio/sound_service.dart' show ClickTrack;
import '../../curriculum/models.dart';
import '../../curriculum/scoring.dart';

/// Hooks the session uses to talk to the outside world.
abstract interface class SessionEffects {
  Future<void> playSequence(List<int> notes);

  /// Plays evenly spaced metronome clicks, the first at [firstAtUs] on the
  /// app clock.
  ClickTrack playClicks({
    required int firstAtUs,
    required double intervalUs,
    required List<bool> accents,
  });
  bool get clickSound;
  int get inputLatencyMs;
  void recordNote(int note, {required bool missed, int? previous});
}

enum ExercisePhase {
  /// Waiting for the player to start (rhythm, ear training).
  ready,

  /// The phone plays (ear training) or shows the pattern (memory).
  presenting,
  countIn,
  playing,

  /// Exercise finished, showing feedback.
  done,
}

/// Runs a lesson: feeds note events to the current exercise, keeps the
/// score and moves on to the next exercise.
class LessonSession extends ChangeNotifier {
  LessonSession({
    required this.lesson,
    required Stream<NoteEvent> events,
    required this.effects,
  }) : score = LessonScore(lesson.promptCount) {
    _subscription = events.listen(_onEvent);
    _startExercise();
  }

  final Lesson lesson;
  final SessionEffects effects;
  final LessonScore score;
  late final StreamSubscription<NoteEvent> _subscription;

  int exerciseIndex = 0;
  ExercisePhase phase = ExercisePhase.ready;

  /// For ordered exercises: index of the next note to play.
  int position = 0;

  /// For ordered exercises: whether the current target was missed already.
  bool _currentMissed = false;

  /// Per position of an ordered exercise: true = correct first time.
  final List<bool?> results = [];

  /// Last wrong note played (for feedback), cleared on the next hit.
  int? wrongNote;

  /// Last correct note (for a short flash).
  int? lastCorrect;

  /// A note that was probably heard instead of the target, but not clearly
  /// enough to count as a mistake: shown in yellow, the player tries again.
  int? unsureNote;

  /// Rhythm: start of beat 0 on the app clock, as it is shown.
  int? rhythmStartUs;

  /// Rhythm: when a strike exactly on beat 0 would be heard by the
  /// microphone.
  int? _heardStartUs;
  bool _timingMeasured = false;
  final List<TimedHit> rhythmPlayed = [];
  List<RhythmHitResult>? rhythmResults;
  List<bool>? dynamicResults;
  Timer? _timer;

  /// Improvisation: notes played so far.
  final List<int> improvised = [];
  List<bool>? improvisationResults;

  /// Correct prompts in the finished exercise / its prompt count.
  int exerciseCorrect = 0;

  bool get finished => exerciseIndex >= lesson.exercises.length;
  Exercise get exercise => lesson.exercises[exerciseIndex];

  /// Progress through the lesson, 0..1.
  double get progress =>
      (exerciseIndex + (phase == ExercisePhase.done ? 1 : 0)) /
      lesson.exercises.length;

  /// The notes of an ordered exercise (FindNote, sequence, ear training).
  List<int> get orderedNotes => switch (exercise) {
    FindNote(:final note) => [note],
    PlaySequence(:final notes) => notes,
    EarTraining(:final notes) => notes,
    _ => const [],
  };

  int? get currentTarget {
    final notes = orderedNotes;
    return position < notes.length ? notes[position] : null;
  }

  ClickTrack? _clicks;
  bool _disposed = false;

  void _cancelTimers() {
    _timer?.cancel();
    _clicks?.stop();
    _clicks = null;
  }

  void _startExercise() {
    _cancelTimers();
    position = 0;
    _currentMissed = false;
    results
      ..clear()
      ..addAll(List.filled(orderedNotes.length, null));
    wrongNote = null;
    lastCorrect = null;
    unsureNote = null;
    rhythmStartUs = null;
    rhythmPlayed.clear();
    rhythmResults = null;
    dynamicResults = null;
    improvised.clear();
    improvisationResults = null;
    exerciseCorrect = 0;
    switch (exercise) {
      case PlaySequence(hidden: true, :final previewMs):
        phase = ExercisePhase.presenting;
        _timer = Timer(Duration(milliseconds: previewMs), () {
          phase = ExercisePhase.playing;
          notifyListeners();
        });
      case EarTraining():
        phase = ExercisePhase.ready;
        unawaited(present());
      case Rhythm():
        phase = ExercisePhase.ready;
      default:
        phase = ExercisePhase.playing;
    }
    notifyListeners();
  }

  /// Ear training: play the phrase (again).
  Future<void> present() async {
    if (finished || _disposed) return;
    final current = exercise;
    if (current is! EarTraining) return;
    // Hearing it again is fine while playing, but not once it is done.
    if (phase == ExercisePhase.done || phase == ExercisePhase.presenting) {
      return;
    }
    phase = ExercisePhase.presenting;
    notifyListeners();
    await effects.playSequence(current.notes);
    if (_disposed || finished) return;
    if (exercise == current && phase == ExercisePhase.presenting) {
      phase = ExercisePhase.playing;
      notifyListeners();
    }
  }

  /// Rhythm: start the count-in.
  void startRhythm() {
    final rhythm = exercise;
    if (rhythm is! Rhythm || phase != ExercisePhase.ready) return;
    final msPerBeat = rhythm.msPerBeat;
    rhythmStartUs =
        nowUs() + ((rhythm.countInBeats + 0.5) * msPerBeat * 1000).round();
    phase = ExercisePhase.countIn;
    if (audioLogging) {
      debugPrint(
        'rhythm: start ${lesson.id}#$exerciseIndex beat0 ${rhythmStartUs}us '
        'bpm ${rhythm.bpm} window ${rhythm.windowMs}ms '
        'latency ${effects.inputLatencyMs}ms metronome ${lesson.metronome}',
      );
    }
    notifyListeners();
    _heardStartUs = rhythmStartUs! + effects.inputLatencyMs * 1000;
    _timingMeasured = false;
    // Audible clicks for the count-in and, in lessons with a metronome, every
    // beat of the rhythm. In other lessons only the visual one goes on.
    if (effects.clickSound) {
      final countIn = rhythm.countInBeats;
      final beats = lesson.metronome ? rhythm.lengthInBeats.round() : 0;
      _clicks = effects.playClicks(
        firstAtUs: rhythmStartUs! - (countIn * msPerBeat * 1000).round(),
        intervalUs: msPerBeat * 1000,
        accents: [
          for (var i = 0; i < countIn; i++) i == 0,
          for (var i = 0; i < beats; i++) i % rhythm.beatsPerBar == 0,
        ],
      );
    }
    _timer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      _tickRhythm(rhythm);
    });
  }

  /// A microphone's share of the delay between a click and hearing it.
  static const _typicalMicrophoneDelayUs = 30000;

  /// The player follows the clicks they hear, which leave the speaker later
  /// than they were sent. Once the microphone has heard the count-in, strikes
  /// are compared with those clicks, and what is shown is moved to match.
  void _measureTiming() {
    final delay = _clicks?.heardDelayUs;
    if (_timingMeasured || delay == null) return;
    _timingMeasured = true;
    final sentUs = rhythmStartUs!;
    _heardStartUs = sentUs + delay;
    rhythmStartUs = sentUs + math.max(0, delay - _typicalMicrophoneDelayUs);
    if (audioLogging) {
      debugPrint('rhythm: beat 0 moved to ${_heardStartUs}us, $delay us later');
    }
  }

  /// Rhythm: current position in beats (negative during count-in).
  double get rhythmBeat {
    final rhythm = exercise;
    if (rhythm is! Rhythm || rhythmStartUs == null) return 0;
    return (nowUs() - rhythmStartUs!) / 1000 / rhythm.msPerBeat;
  }

  void _tickRhythm(Rhythm rhythm) {
    if (exercise != rhythm) return;
    // As late as possible, to have heard more clicks.
    if (phase == ExercisePhase.countIn && rhythmBeat > -0.4) _measureTiming();
    final beat = rhythmBeat;
    if (phase == ExercisePhase.countIn &&
        beat >= -rhythm.windowMs / rhythm.msPerBeat) {
      phase = ExercisePhase.playing;
    }
    // Detection reports a strike ~250 ms after it happened, so wait a bit
    // longer than the timing window before judging.
    final endBeat =
        rhythm.lengthInBeats +
        (rhythm.windowMs + detectionDelayMs) / rhythm.msPerBeat;
    if (phase == ExercisePhase.playing && beat > endBeat) {
      _timer?.cancel();
      _finishRhythm(rhythm);
    }
    notifyListeners();
  }

  /// How long after a strike it can take until it is reported.
  static const detectionDelayMs = 350;

  void _finishRhythm(Rhythm rhythm) {
    final results = judgeRhythm(rhythm, rhythmPlayed);
    rhythmResults = results;
    if (audioLogging) {
      for (final r in results) {
        debugPrint(
          'rhythm: expected ${r.expected.note} at '
          '${r.expectedMs.toStringAsFixed(0)}ms: '
          '${r.offsetMs?.toStringAsFixed(0) ?? 'missed'}',
        );
      }
    }
    var correct = 0;
    if (rhythm.scoreDynamics) {
      dynamicResults = judgeDynamics(results);
      correct = dynamicResults!.where((ok) => ok).length;
    } else {
      correct = results.where((r) => r.hit).length;
    }
    for (var i = 0; i < results.length; i++) {
      final note = results[i].expected.note;
      final previous = i > 0 ? results[i - 1].expected.note : null;
      if (note >= 0) {
        effects.recordNote(
          note,
          missed: !results[i].hit,
          previous: previous != null && previous >= 0 ? previous : null,
        );
      }
    }
    _completeExercise(correct, results.length);
  }

  void _onEvent(NoteEvent event) {
    if (finished) return;
    final current = exercise;
    switch (current) {
      case Rhythm():
        if (phase != ExercisePhase.playing && phase != ExercisePhase.countIn) {
          return;
        }
        if (rhythmStartUs == null) return;
        final startUs = event.simulated ? rhythmStartUs! : _heardStartUs!;
        final timeMs = (event.timeUs - startUs) / 1000;
        // Map restrikes of the expected note (see NoteEvent.matches).
        final note = _rhythmNoteFor(current, event, timeMs);
        if (audioLogging) {
          debugPrint(
            'rhythm: heard ${event.note} as $note at ${event.timeUs}us '
            '= ${timeMs.toStringAsFixed(0)}ms, reported ${nowUs()}us',
          );
        }
        rhythmPlayed.add(
          TimedHit(timeMs: timeMs, note: note, loudnessDb: event.loudnessDb),
        );
        notifyListeners();
      case Improvisation():
        if (phase != ExercisePhase.playing || event.note < 0) return;
        if (_inRefractory(event)) return;
        final allowed = current.allowedNotes.contains(event.note);
        // Only count a note outside the rules if it clearly is not one of
        // the allowed notes; otherwise let the player go on.
        if (!allowed &&
            !current.allowedNotes.every(
              (a) => event.judge(a) == Judgement.wrong,
            )) {
          _showUnsure(event.note);
          return;
        }
        _lastAcceptedUs = event.timeUs;
        improvised.add(event.note);
        unsureNote = null;
        if (allowed) {
          lastCorrect = event.note;
          wrongNote = null;
        } else {
          wrongNote = event.note;
          lastCorrect = null;
        }
        if (improvised.length >= current.noteCount) {
          final results = judgeImprovisation(current, improvised);
          improvisationResults = results;
          _completeExercise(results.where((r) => r).length, results.length);
        }
        notifyListeners();
      default:
        if (phase != ExercisePhase.playing) return;
        _onOrderedEvent(event);
    }
  }

  int _rhythmNoteFor(Rhythm rhythm, NoteEvent event, double timeMs) {
    // Find the closest expected hit; accept a weaker match for restrikes.
    RhythmHit? closest;
    var closestIndex = -1;
    var distance = double.infinity;
    for (var i = 0; i < rhythm.hits.length; i++) {
      final d = (rhythm.hits[i].beat * rhythm.msPerBeat - timeMs).abs();
      if (d < distance) {
        distance = d;
        closest = rhythm.hits[i];
        closestIndex = i;
      }
    }
    if (closest == null || distance > rhythm.windowMs) return event.note;
    final previous = closestIndex > 0
        ? rhythm.hits[closestIndex - 1].note
        : null;
    return event.matches(closest.note, previousExpected: previous)
        ? closest.note
        : event.note;
  }

  /// When the last ordered note was accepted.
  int? _lastAcceptedUs;

  /// Ignore onsets this soon after an accepted note: they are almost always
  /// the bloom of that strike rather than a new one.
  static const _refractoryUs = 150000;

  bool _inRefractory(NoteEvent event) =>
      !event.simulated &&
      _lastAcceptedUs != null &&
      event.timeUs - _lastAcceptedUs! < _refractoryUs;

  void _onOrderedEvent(NoteEvent event) {
    final target = currentTarget;
    if (target == null) return;
    if (_inRefractory(event)) return;
    final notes = orderedNotes;
    final previous = position > 0 ? notes[position - 1] : null;
    final judgement = event.judge(target, previousExpected: previous);
    if (audioLogging) {
      debugPrint(
        'lesson: expected $target, heard ${event.note}'
        '${event.faint ? ' (faint)' : ''}: $judgement',
      );
    }
    if (judgement == Judgement.unsure) {
      _showUnsure(event.note);
      return;
    }
    unsureNote = null;
    if (judgement == Judgement.correct) {
      results[position] = !_currentMissed;
      if (target >= 0) {
        effects.recordNote(
          target,
          missed: _currentMissed,
          previous: previous != null && previous >= 0 ? previous : null,
        );
      }
      lastCorrect = target;
      wrongNote = null;
      _currentMissed = false;
      _lastAcceptedUs = event.timeUs;
      position++;
      if (position >= notes.length) {
        _completeExercise(results.where((r) => r == true).length, notes.length);
      }
    } else {
      _currentMissed = true;
      wrongNote = event.note;
      lastCorrect = null;
    }
    notifyListeners();
  }

  void _showUnsure(int note) {
    unsureNote = note;
    wrongNote = null;
    lastCorrect = null;
    notifyListeners();
  }

  void _completeExercise(int correct, int total) {
    exerciseCorrect = correct;
    score.recordMany(correct, total);
    phase = ExercisePhase.done;
    notifyListeners();
  }

  /// Moves on after an exercise is done.
  void next() {
    if (phase != ExercisePhase.done) return;
    exerciseIndex++;
    if (!finished) {
      _startExercise();
    } else {
      notifyListeners();
    }
  }

  /// Skips an exercise the player cannot do (counts as all wrong).
  void skip() {
    if (finished) return;
    _cancelTimers();
    if (phase != ExercisePhase.done) {
      // Skipped notes are mistakes too, so they come up in practice.
      final notes = orderedNotes;
      for (var i = position; i < notes.length; i++) {
        if (notes[i] >= 0) effects.recordNote(notes[i], missed: true);
      }
      _completeExercise(0, exercise.promptCount);
    }
    next();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimers();
    _subscription.cancel();
    super.dispose();
  }
}
