import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../curriculum/models.dart';
import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/motion.dart';

class LessonResult {
  const LessonResult({
    required this.lesson,
    required this.stars,
    required this.accuracy,
  });

  final Lesson lesson;

  /// Null for practice sessions (no stars).
  final int? stars;
  final double accuracy;
}

class ResultScreen extends StatelessWidget {
  const ResultScreen({required this.result, super.key});

  final LessonResult result;

  /// The stars pop in first; the details follow.
  static const _afterStars = Duration(milliseconds: 700);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stars = result.stars;
    final failed = stars == 0;
    final percent = (result.accuracy * 100).round();
    return CalmBackground(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Entrance(
                  child: Text(
                    failed ? l10n.lessonFailed : l10n.lessonComplete,
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Entrance(
                  delay: const Duration(milliseconds: 100),
                  child: Text(
                    result.lesson.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 32),
                if (stars != null)
                  StarRow(stars: stars, size: 64, animate: true),
                const SizedBox(height: 24),
                Entrance(
                  delay: _afterStars,
                  child: TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: percent),
                    duration: Motion.of(context, const Duration(seconds: 1)),
                    curve: Motion.enter,
                    builder: (context, value, _) => Text(
                      l10n.accuracy(value),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Entrance(
                  delay: _afterStars + const Duration(milliseconds: 150),
                  child: Text(
                    failed
                        ? l10n.lessonFailedBody
                        : stars == 3
                        ? l10n.perfectRun
                        : stars == null
                        ? ''
                        : l10n.threeStarHint,
                    textAlign: TextAlign.center,
                  ),
                ),
                const Spacer(),
                if (failed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => context.pushReplacement(
                          '/lesson/${result.lesson.id}',
                        ),
                        child: Text(l10n.retry),
                      ),
                    ),
                  ),
                Entrance(
                  delay: _afterStars + const Duration(milliseconds: 300),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => context.go('/'),
                      child: Text(l10n.continueButton),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 3 stars, [stars] of them filled. Optionally pops them in one by one.
class StarRow extends StatelessWidget {
  const StarRow({
    required this.stars,
    this.size = 16,
    this.animate = false,
    super.key,
  });

  final int stars;
  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          animate
              ? TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 500 + 350 * i),
                  curve: Curves.elasticOut,
                  builder: (context, t, child) => Transform.scale(
                    scale: i < stars ? t.clamp(0, 1.3) : 1,
                    child: child,
                  ),
                  child: _star(i),
                )
              : _star(i),
      ],
    );
  }

  Widget _star(int i) => Icon(
    i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
    size: size,
    color: i < stars ? AppColors.gold : AppColors.sage.withValues(alpha: 0.6),
  );
}
