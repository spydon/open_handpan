import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../instrument/instrument_setup.dart';
import '../../l10n/app_localizations.dart';
import '../../practice/practice_generator.dart';
import '../../progress/progress.dart';
import '../../theme.dart';
import '../lesson/lesson_screen.dart';

class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  // Generated once (on first build) so the lesson does not change while it
  // is played.
  late final _lesson = buildPracticeLesson(
    ref.read(progressProvider).stats,
    seed: DateTime.now().millisecondsSinceEpoch,
    noteCount: ref.read(currentScaleProvider).length,
    title: AppLocalizations.of(context).practiceHub,
  );

  @override
  Widget build(BuildContext context) {
    final lesson = _lesson;
    if (lesson == null) {
      final l10n = AppLocalizations.of(context);
      return CalmBackground(
        child: Scaffold(
          appBar: AppBar(title: Text(l10n.practiceHub)),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(l10n.practiceEmpty, textAlign: TextAlign.center),
            ),
          ),
        ),
      );
    }
    return LessonScreen(lesson: lesson, isPractice: true);
  }
}
