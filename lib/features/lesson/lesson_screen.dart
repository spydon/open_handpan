import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/note_input.dart';
import '../../audio/sound_service.dart';
import '../../curriculum/models.dart';
import '../../l10n/app_localizations.dart';
import '../../progress/progress.dart';
import '../../settings.dart';
import '../../theme.dart';
import '../../widgets/mic_status.dart';
import '../../widgets/motion.dart';
import 'exercise_view.dart';
import 'lesson_session.dart';
import 'result_screen.dart';

class _Effects implements SessionEffects {
  _Effects(this.ref);

  final WidgetRef ref;

  @override
  Future<void> playSequence(List<int> notes) =>
      ref.read(soundServiceProvider).playSequence(notes);

  @override
  ClickTrack playClicks({
    required int firstAtUs,
    required double intervalUs,
    required List<bool> accents,
  }) => ref
      .read(soundServiceProvider)
      .playClicks(
        firstAtUs: firstAtUs,
        intervalUs: intervalUs,
        accents: accents,
      );

  @override
  bool get clickSound => ref.read(settingsProvider).countInSound;

  @override
  int get inputLatencyMs => ref.read(settingsProvider).inputLatencyMs;

  @override
  void recordNote(int note, {required bool missed, int? previous}) => ref
      .read(progressProvider.notifier)
      .recordNote(note, missed: missed, previous: previous);
}

/// Plays a [Lesson]. Used for curriculum lessons and practice sessions.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({
    required this.lesson,
    this.isPractice = false,
    super.key,
  });

  final Lesson lesson;
  final bool isPractice;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  late final NoteInput _input = ref.read(noteInputProvider);
  // Riverpod's ref cannot be used in dispose, so keep what is needed there.
  late final ProgressNotifier _progress = ref.read(progressProvider.notifier);
  late final LessonSession _session;
  Timer? _autoAdvance;
  Timer? _autoStart;
  int _shownExercise = -1;
  ExercisePhase? _shownPhase;

  @override
  void initState() {
    super.initState();
    _progress; // Initialise before dispose may need it.
    _session = LessonSession(
      lesson: widget.lesson,
      events: _input.events,
      effects: _Effects(ref),
    )..addListener(_onSessionChanged);
    unawaited(_input.acquire());
    unawaited(ref.read(soundServiceProvider).warmUp());
    _onSessionChanged();
  }

  @override
  void dispose() {
    _autoAdvance?.cancel();
    _autoStart?.cancel();
    _session
      ..removeListener(_onSessionChanged)
      ..dispose();
    unawaited(_input.release());
    unawaited(_progress.flush());
    super.dispose();
  }

  /// The lesson runs hands-free: exercises advance by themselves and rhythm
  /// exercises start after a short look at the pattern.
  void _onSessionChanged() {
    if (_session.finished) {
      _finish();
      return;
    }
    final changed =
        _shownExercise != _session.exerciseIndex ||
        _shownPhase != _session.phase;
    if (!changed) return;
    _shownExercise = _session.exerciseIndex;
    _shownPhase = _session.phase;
    _autoAdvance?.cancel();
    _autoStart?.cancel();
    if (_session.phase == ExercisePhase.done) {
      final exercise = _session.exercise;
      final perfect = _session.exerciseCorrect == exercise.promptCount;
      final delay = switch (exercise) {
        Rhythm() || Improvisation() => const Duration(milliseconds: 3000),
        _ when !perfect => const Duration(milliseconds: 1800),
        _ => const Duration(milliseconds: 900),
      };
      _autoAdvance = Timer(delay, _session.next);
    } else if (_session.phase == ExercisePhase.ready &&
        _session.exercise is Rhythm) {
      _autoStart = Timer(
        const Duration(milliseconds: 2500),
        _session.startRhythm,
      );
    }
  }

  bool _finishing = false;

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final score = _session.score;
    final progress = ref.read(progressProvider.notifier);
    if (widget.isPractice) {
      await progress.completePractice();
    } else {
      await progress.completeLesson(widget.lesson.id, score.stars);
    }
    if (!mounted) return;
    context.pushReplacement(
      '/result',
      extra: LessonResult(
        lesson: widget.lesson,
        stars: widget.isPractice ? null : score.stars,
        accuracy: score.accuracy,
      ),
    );
  }

  Future<void> _confirmQuit() async {
    final l10n = AppLocalizations.of(context);
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.quitLessonTitle),
        content: Text(l10n.quitLessonBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.stay),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.quit),
          ),
        ],
      ),
    );
    if (quit == true && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: CalmBackground(
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: _session,
              builder: (context, _) {
                if (_session.finished) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Column(
                  children: [
                    _Header(progress: _session.progress, onClose: _confirmQuit),
                    MicStatusBanner(input: _input),
                    Expanded(
                      // Each exercise comes in from the right, like turning a
                      // page.
                      child: FadeSlideSwitcher(
                        duration: Motion.long,
                        child: ExerciseView(
                          key: ValueKey(_session.exerciseIndex),
                          session: _session,
                        ),
                      ),
                    ),
                    _Footer(session: _session),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.progress, required this.onClose});

  final double progress;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 20, 8),
      child: Row(
        children: [
          IconButton(onPressed: onClose, icon: const Icon(Icons.close)),
          const SizedBox(width: 4),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
              builder: (context, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 12,
                  backgroundColor: AppColors.sage.withValues(alpha: 0.25),
                  color: AppColors.teal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.session});

  final LessonSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final done = session.phase == ExercisePhase.done;
    final exercise = session.exercise;
    final perfect = session.exerciseCorrect == exercise.promptCount;
    final color = perfect ? AppColors.correct : AppColors.gold;
    return AnimatedContainer(
      duration: Motion.of(context, Motion.medium),
      curve: Motion.enter,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: done ? color.withValues(alpha: 0.18) : Colors.transparent,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // The result slides up into the footer.
      child: FadeSlideSwitcher(
        direction: AxisDirection.up,
        distance: 0.5,
        alignment: Alignment.bottomCenter,
        child: done
            ? Row(
                key: const ValueKey('done'),
                children: [
                  Pop(
                    trigger: session.exerciseIndex,
                    child: Icon(
                      perfect ? Icons.check_circle : Icons.self_improvement,
                      color: color,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          perfect ? l10n.correct : l10n.almost,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          l10n.exerciseResult(
                            session.exerciseCorrect,
                            exercise.promptCount,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: session.next,
                    child: Text(l10n.continueButton),
                  ),
                ],
              )
            : Row(
                key: const ValueKey('playing'),
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: session.skip, child: Text(l10n.skip)),
                ],
              ),
      ),
    );
  }
}
