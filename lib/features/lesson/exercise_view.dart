import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/note_input.dart';
import '../../audio/sound_service.dart';
import '../../curriculum/models.dart';
import '../../l10n/app_localizations.dart';
import '../../settings.dart';
import '../../theme.dart';
import '../../widgets/handpan_diagram.dart';
import '../../widgets/motion.dart';
import '../../widgets/staff_view.dart';
import '../../widgets/tab_view.dart';
import 'lesson_session.dart';

/// Shows the current exercise of a [LessonSession].
class ExerciseView extends ConsumerWidget {
  const ExerciseView({required this.session, super.key});

  final LessonSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = ref.watch(currentScaleProvider);
    final settings = ref.watch(settingsProvider);
    final input = ref.watch(noteInputProvider);
    final exercise = session.exercise;
    final l10n = AppLocalizations.of(context);

    // Staff notation is only used once the player learns to read it
    // (sight-reading); before that, notes are written as field numbers.
    final notation = switch (exercise.notation) {
      Notation.tab || Notation.staff => exercise.notation,
      Notation.diagram => null,
    };
    final showDiagram = exercise.notation != Notation.staff;
    final onTap = settings.tapInput ? input.simulate : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 700;
        final diagram = showDiagram
            ? HandpanDiagram(
                scale: scale,
                marks: _marks(exercise),
                sequence: _sequence(exercise),
                // Replay the arrows for each exercise, and when a memory
                // pattern is shown.
                sequenceKey: (session.exerciseIndex, _notesHidden),
                onTap: onTap,
              )
            : (onTap != null
                  // Sight-reading: keep a small, unmarked diagram for taps.
                  ? Opacity(
                      opacity: 0.5,
                      child: HandpanDiagram(scale: scale, onTap: onTap),
                    )
                  : null);
        final info = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Instructions and buttons change with the phase (e.g. showing
            // and then hiding a memory pattern).
            FadeSlideSwitcher(
              direction: AxisDirection.up,
              distance: 0.3,
              child: Text(
                _instruction(l10n, exercise),
                key: ValueKey(_instruction(l10n, exercise)),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 8),
            FadeSlideSwitcher(
              direction: AxisDirection.up,
              distance: 0.3,
              child: KeyedSubtree(
                key: ValueKey(session.phase),
                child: _Extras(session: session),
              ),
            ),
            if (notation != null) ...[
              const SizedBox(height: 12),
              exercise is Rhythm
                  ? _RhythmNotation(session: session, notation: notation)
                  : _notation(ref, notation),
            ],
          ],
        );
        final content = wide
            ? Row(
                children: [
                  Expanded(child: Center(child: info)),
                  if (diagram != null)
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: diagram,
                        ),
                      ),
                    ),
                ],
              )
            : Column(
                children: [
                  info,
                  const SizedBox(height: 16),
                  if (diagram != null)
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: diagram,
                        ),
                      ),
                    ),
                ],
              );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: content,
        );
      },
    );
  }

  String _instruction(AppLocalizations l10n, Exercise exercise) {
    if (exercise.instruction case final instruction?) {
      if (!(exercise is PlaySequence && exercise.hidden)) return instruction;
    }
    return switch (exercise) {
      FindNote() => l10n.findNoteInstruction,
      PlaySequence(hidden: true) =>
        session.phase == ExercisePhase.presenting
            ? l10n.memoryShowInstruction
            : l10n.memoryPlayInstruction,
      PlaySequence() => l10n.sequenceInstruction,
      EarTraining() => l10n.earInstruction,
      Rhythm() => l10n.rhythmInstruction,
      Improvisation(:final noteCount) => l10n.improviseInstruction(noteCount),
    };
  }

  bool get _notesHidden {
    final exercise = session.exercise;
    return switch (exercise) {
      PlaySequence(hidden: true) => session.phase != ExercisePhase.presenting,
      EarTraining() => true,
      _ => false,
    };
  }

  /// The next notes to play, numbered on the diagram. While a memory
  /// pattern is shown, all of it; otherwise a few steps ahead.
  List<int> _sequence(Exercise exercise) {
    if (_notesHidden || session.phase == ExercisePhase.done) return const [];
    final notes = session.orderedNotes;
    if (notes.length < 2) return const [];
    final memorising =
        exercise is PlaySequence && session.phase == ExercisePhase.presenting;
    final start = memorising ? 0 : session.position;
    final end = memorising ? notes.length : math.min(start + 4, notes.length);
    return notes.sublist(math.min(start, end), end);
  }

  Map<int, FieldMark> _marks(Exercise exercise) {
    final marks = <int, FieldMark>{};
    switch (exercise) {
      case Rhythm():
        final upcoming = _upcomingRhythmHit(exercise);
        if (upcoming != null && upcoming.note >= 0) {
          marks[upcoming.note] = FieldMark.target;
        }
      case Improvisation():
        for (final note in exercise.allowedNotes) {
          marks[note] = FieldMark.upcoming;
        }
        if (session.improvised.isEmpty && exercise.startOn != null) {
          marks[exercise.startOn!] = FieldMark.target;
        }
        if (exercise.endOn != null &&
            session.improvised.length == exercise.noteCount - 1) {
          marks[exercise.endOn!] = FieldMark.target;
        }
      default:
        if (!_notesHidden && session.phase != ExercisePhase.done) {
          final notes = session.orderedNotes;
          final next = session.position + 1;
          if (next < notes.length) marks[notes[next]] = FieldMark.upcoming;
          if (session.currentTarget case final target?) {
            marks[target] = FieldMark.target;
          }
        }
    }
    if (session.lastCorrect case final correct? when correct >= 0) {
      marks[correct] = FieldMark.correct;
    }
    if (session.wrongNote case final wrong? when wrong >= 0) {
      marks[wrong] = FieldMark.wrong;
    }
    if (session.unsureNote case final unsure? when unsure >= 0) {
      marks[unsure] = FieldMark.unsure;
    }
    return marks;
  }

  RhythmHit? _upcomingRhythmHit(Rhythm rhythm) {
    if (session.phase == ExercisePhase.ready) {
      return rhythm.hits.firstOrNull;
    }
    final beat = session.rhythmBeat;
    for (final hit in rhythm.hits) {
      if (hit.beat > beat - 0.15) return hit;
    }
    return null;
  }

  Widget _notation(WidgetRef ref, Notation notation) {
    final exercise = session.exercise;
    final notes = session.orderedNotes;
    final hidden = _notesHidden;
    // Long sequences are shown a page at a time so the notes stay readable.
    const perPage = 8;
    final paged = notes.length > perPage;
    final start = paged
        ? (session.position.clamp(0, notes.length - 1) ~/ perPage) * perPage
        : 0;
    final end = paged ? (start + perPage).clamp(0, notes.length) : notes.length;
    final count = end - start;
    // Short sequences stay together in the middle rather than spreading out.
    final slots = paged ? perPage : math.max(count, 6);
    double xOf(int i) => 0.5 + (i - start - (count - 1) / 2) / slots;
    Hand? handOf(int i) =>
        exercise is PlaySequence ? exercise.hands?.elementAtOrNull(i) : null;
    final result = session.results.elementAtOrNull;
    if (notation == Notation.staff) {
      return StaffView(
        scale: ref.watch(currentScaleProvider),
        notes: [
          for (var i = start; i < end; i++)
            StaffNote(
              note: notes[i],
              x: xOf(i),
              hand: handOf(i),
              state: switch (result(i)) {
                true => StaffNoteState.correct,
                false => StaffNoteState.wrong,
                null when hidden => StaffNoteState.hidden,
                null when i == session.position => StaffNoteState.active,
                null => StaffNoteState.normal,
              },
            ),
        ],
      );
    }
    return TabView(
      notes: [
        for (var i = start; i < end; i++)
          TabNote(
            note: notes[i],
            x: xOf(i),
            hand: handOf(i),
            state: switch (result(i)) {
              true => TabNoteState.correct,
              false => TabNoteState.wrong,
              null when hidden => TabNoteState.hidden,
              null when i == session.position => TabNoteState.active,
              null => TabNoteState.normal,
            },
          ),
      ],
    );
  }
}

class _RhythmNotation extends ConsumerWidget {
  const _RhythmNotation({required this.session, required this.notation});

  final LessonSession session;
  final Notation notation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rhythm = session.exercise as Rhythm;
    final length = rhythm.lengthInBeats;
    final results = session.rhythmResults;
    final dynamics = session.dynamicResults;
    final beat = session.rhythmBeat;

    // Hits judged live: an expected hit is green once a matching note was
    // played inside its window.
    bool? liveResult(int i) {
      if (results != null) {
        return dynamics != null ? dynamics[i] : results[i].hit;
      }
      final hit = rhythm.hits[i];
      final expectedMs = hit.beat * rhythm.msPerBeat;
      final played = session.rhythmPlayed.any(
        (p) =>
            p.note == hit.note &&
            (p.timeMs - expectedMs).abs() <= rhythm.windowMs,
      );
      if (played) return true;
      // Strikes are reported a while after they happen, so don't call it a
      // miss before a strike at the end of the window would be known.
      if (beat * rhythm.msPerBeat >
          expectedMs + rhythm.windowMs + LessonSession.detectionDelayMs) {
        return false;
      }
      return null;
    }

    // Long rhythms are shown a few bars at a time, following the playhead.
    final perBar = rhythm.beatsPerBar;
    final pageBeats = (perBar * (8 ~/ perBar).clamp(1, 8)).toDouble();
    final running =
        session.phase == ExercisePhase.playing ||
        session.phase == ExercisePhase.countIn;
    final paged = length > pageBeats;
    final start = paged && running
        ? (beat.clamp(0.0, length - 0.001) / pageBeats).floor() * pageBeats
        : 0.0;
    final span = paged ? pageBeats : length;
    final shown = [
      for (var i = 0; i < rhythm.hits.length; i++)
        if (rhythm.hits[i].beat >= start && rhythm.hits[i].beat < start + span)
          i,
    ];

    final Widget notes;
    if (notation == Notation.staff) {
      notes = StaffView(
        scale: ref.watch(currentScaleProvider),
        barLines: [
          for (
            var b = start + perBar;
            b < start + span && b < length;
            b += perBar
          )
            (b - start) / span,
        ],
        playhead: running ? ((beat - start) / span).clamp(0.0, 1.0) : null,
        notes: [
          for (final i in shown)
            StaffNote(
              note: rhythm.hits[i].note,
              x: (rhythm.hits[i].beat - start + 0.15) / span,
              dynamic: rhythm.hits[i].dynamic,
              hand: rhythm.hits[i].hand,
              state: switch (liveResult(i)) {
                true => StaffNoteState.correct,
                false => StaffNoteState.wrong,
                null => StaffNoteState.normal,
              },
            ),
        ],
      );
    } else {
      // Off-beats ("+") are only counted when the pattern has some; in 6/8
      // and similar meters each eighth is a beat of its own.
      final halves =
          rhythm.beatUnit != 8 &&
          shown.any((i) => rhythm.hits[i].beat % 1 != 0);
      // Notes sit in the middle of their beat (or half beat), and the
      // playhead passes them as they are due.
      final offset = halves ? 0.25 : 0.5;
      double xOf(double b) => (b - start + offset) / span;
      notes = TabView(
        playhead: running ? xOf(beat).clamp(0.0, 1.0) : null,
        bars: [
          for (var b = start; b < start + span && b < length; b += perBar)
            TabMeasure(
              number: (b / perBar).round() + 1,
              start: xOf(b),
              end: xOf(b + perBar),
              counts: [
                for (var i = 0; i < perBar; i++) ...[
                  ('${i + 1}', xOf(b + i)),
                  if (halves) ('+', xOf(b + i + 0.5)),
                ],
              ],
            ),
        ],
        notes: [
          for (final i in shown)
            TabNote(
              note: rhythm.hits[i].note,
              x: xOf(rhythm.hits[i].beat),
              dynamic: rhythm.hits[i].dynamic,
              hand: rhythm.hits[i].hand,
              state: switch (liveResult(i)) {
                true => TabNoteState.correct,
                false => TabNoteState.wrong,
                null => TabNoteState.normal,
              },
            ),
        ],
      );
    }
    return Column(
      children: [
        notes,
        const SizedBox(height: 8),
        _BeatPulse(session: session, rhythm: rhythm),
      ],
    );
  }
}

/// A visual metronome: dots per beat of the bar, the current one glowing.
class _BeatPulse extends StatelessWidget {
  const _BeatPulse({required this.session, required this.rhythm});

  final LessonSession session;
  final Rhythm rhythm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final running =
        session.phase == ExercisePhase.playing ||
        session.phase == ExercisePhase.countIn;
    final beat = session.rhythmBeat;
    final current = running ? beat.floor() % rhythm.beatsPerBar : -1;
    final within = beat - beat.floor();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < rhythm.beatsPerBar; i++)
              Container(
                margin: const EdgeInsets.all(6),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == current
                      ? AppColors.gold.withValues(alpha: 1 - within * 0.7)
                      : AppColors.sage.withValues(alpha: 0.3),
                ),
              ),
          ],
        ),
        Text(
          session.phase == ExercisePhase.countIn
              ? '${l10n.countIn} ${(-beat).ceil().clamp(1, rhythm.countInBeats)}'
              : l10n.bpm(rhythm.bpm),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        if (rhythm.scoreDynamics)
          Text(l10n.dynamicsHint, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Buttons and hints below the instruction.
class _Extras extends ConsumerWidget {
  const _Extras({required this.session});

  final LessonSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final exercise = session.exercise;
    final sound = ref.read(soundServiceProvider);
    final playing = session.phase == ExercisePhase.playing;

    switch (exercise) {
      case EarTraining():
        return OutlinedButton.icon(
          onPressed:
              session.phase == ExercisePhase.presenting ||
                  session.phase == ExercisePhase.done
              ? null
              : session.present,
          icon: const Icon(Icons.hearing),
          label: Text(
            session.phase == ExercisePhase.presenting
                ? l10n.phonePlaying
                : l10n.hearAgain,
          ),
        );
      case FindNote(:final note) when settings.exampleSounds && playing:
        return TextButton.icon(
          onPressed: () => sound.playNote(note),
          icon: const Icon(Icons.volume_up_outlined),
          label: Text(l10n.hearExample),
        );
      case PlaySequence(hidden: false, :final notes)
          when settings.exampleSounds && playing:
        return TextButton.icon(
          onPressed: () => sound.playSequence(notes),
          icon: const Icon(Icons.volume_up_outlined),
          label: Text(l10n.hearExample),
        );
      case Rhythm() when session.phase == ExercisePhase.ready:
        return FilledButton.icon(
          onPressed: session.startRhythm,
          icon: const Icon(Icons.play_arrow),
          label: Text(l10n.start),
        );
      case Improvisation(:final startOn, :final endOn):
        return Column(
          children: [
            if (startOn != null) Text(l10n.improviseStartOn),
            if (endOn != null)
              Text(endOn == 0 ? l10n.improviseEndOn : l10n.improviseEndOnNote),
            const SizedBox(height: 8),
            Text(
              '${session.improvised.length} / ${exercise.noteCount}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ],
        );
      default:
        return const SizedBox(height: 40);
    }
  }
}
