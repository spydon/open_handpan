import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/note_input.dart';
import '../../calibration/calibration_controller.dart';
import '../../calibration/calibration_profile.dart';
import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/handpan_diagram.dart';
import '../../widgets/mic_status.dart';
import '../../widgets/motion.dart';

class CalibrationScreen extends ConsumerStatefulWidget {
  const CalibrationScreen({super.key});

  @override
  ConsumerState<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends ConsumerState<CalibrationScreen> {
  late final _controller = CalibrationController(
    input: ref.read(noteInputProvider),
    scale: ref.read(currentScaleProvider),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final result = _controller.result;
    if (result != null) {
      _controller.restoreTo = result;
      await ref.read(calibrationProvider.notifier).save(result);
    }
    if (mounted) _leave();
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scale = ref.watch(currentScaleProvider);
    final input = ref.watch(noteInputProvider);
    final text = Theme.of(context).textTheme;
    return CalmBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.calibrationTitle)),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final c = _controller;
              final Widget body = switch (c.step) {
                CalibrationStep.intro => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.calibrationIntro, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    FilledButton(onPressed: c.begin, child: Text(l10n.begin)),
                    TextButton(
                      onPressed: _leave,
                      child: Text(l10n.calibrationSkip),
                    ),
                  ],
                ),
                CalibrationStep.quiet => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.calibrationQuiet, style: text.titleLarge),
                    const SizedBox(height: 24),
                    const CircularProgressIndicator(),
                  ],
                ),
                CalibrationStep.notes => Column(
                  children: [
                    FadeSlideSwitcher(
                      direction: AxisDirection.up,
                      distance: 0.3,
                      duration: Motion.short,
                      child: Text(
                        c.lastHeard != null
                            ? l10n.calibrationHeard
                            : c.retry
                            ? l10n.calibrationRetry
                            : l10n.calibrationStrike,
                        key: ValueKey((c.lastHeard, c.retry)),
                        style: text.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    FadeSlideSwitcher(
                      direction: AxisDirection.up,
                      distance: 0.5,
                      child: Text(
                        '${c.noteIndex + 1} / ${scale.length}',
                        key: ValueKey(c.noteIndex),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // One dot per strike of this note.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (
                          var i = 0;
                          i < CalibrationController.strikesPerNote;
                          i++
                        )
                          Pop(
                            trigger: (c.noteIndex, i < c.strikes.length),
                            child: AnimatedContainer(
                              duration: Motion.of(context, Motion.short),
                              margin: const EdgeInsets.all(4),
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < c.strikes.length
                                    ? AppColors.correct
                                    : AppColors.sage.withValues(alpha: 0.3),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: HandpanDiagram(
                          scale: scale,
                          marks: {
                            for (var i = 0; i < c.noteIndex; i++)
                              i: FieldMark.correct,
                            if (c.noteIndex < scale.length)
                              c.noteIndex: c.lastHeard != null
                                  ? FieldMark.correct
                                  : c.retry
                                  ? FieldMark.wrong
                                  : FieldMark.target,
                          },
                        ),
                      ),
                    ),
                    TextButton(onPressed: c.skipNote, child: Text(l10n.skip)),
                  ],
                ),
                CalibrationStep.taks => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.back_hand_outlined, size: 64),
                    const SizedBox(height: 16),
                    Text(
                      l10n.calibrationTak,
                      style: text.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    FadeSlideSwitcher(
                      direction: AxisDirection.up,
                      distance: 0.5,
                      child: Text(
                        l10n.calibrationTakCount(c.takFeatures.length),
                        key: ValueKey(c.takFeatures.length),
                      ),
                    ),
                    TextButton(onPressed: c.skipTaks, child: Text(l10n.skip)),
                  ],
                ),
                CalibrationStep.done => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Pop(
                      trigger: CalibrationStep.done,
                      child: Icon(
                        Icons.check_circle,
                        color: AppColors.correct,
                        size: 64,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(l10n.calibrationDone, style: text.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      l10n.calibrationTuning(
                        c.result!.referenceA4.toStringAsFixed(0),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (c.offNotes > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          l10n.calibrationOffNotes(c.offNotes),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(onPressed: _save, child: Text(l10n.save)),
                  ],
                ),
              };
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (c.step != CalibrationStep.intro &&
                        c.step != CalibrationStep.done)
                      MicStatusBanner(input: input),
                    Expanded(
                      child: FadeSlideSwitcher(
                        alignment: Alignment.center,
                        child: KeyedSubtree(
                          key: ValueKey(c.step),
                          child: Center(child: body),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
