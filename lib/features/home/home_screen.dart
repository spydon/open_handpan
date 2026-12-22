import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../calibration/calibration_profile.dart';
import '../../curriculum/curriculum_provider.dart';
import '../../curriculum/models.dart';
import '../../l10n/app_localizations.dart';
import '../../progress/progress.dart';
import '../../progress/streak.dart';
import '../../progress/unlock_rules.dart';
import '../../theme.dart';
import '../../widgets/motion.dart';
import '../lesson/result_screen.dart';

final unlockRulesProvider = Provider<UnlockRules>(
  (ref) => UnlockRules(
    ref.watch(curriculumProvider),
    ref.watch(progressProvider).stars,
  ),
);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _nextKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _nextKey.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          alignment: 0.4,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final curriculum = ref.watch(curriculumProvider);
    final rules = ref.watch(unlockRulesProvider);
    final calibrated = ref.watch(calibrationProvider) != null;
    final next = rules.nextLesson;

    return CalmBackground(
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: _TopBar()),
              if (!calibrated)
                const SliverToBoxAdapter(child: _CalibrationBanner()),
              const SliverToBoxAdapter(child: _PracticeCard()),
              for (final (i, unit) in curriculum.units.indexed) ...[
                SliverToBoxAdapter(
                  child: _UnitHeader(unit: unit, index: i),
                ),
                for (final section in unit.sections)
                  SliverToBoxAdapter(
                    child: _SectionPath(
                      section: section,
                      rules: rules,
                      nextLesson: next,
                      nextKey: _nextKey,
                    ),
                  ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 48)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(progressProvider);
    final today = Day.fromDateTime(ref.watch(clockProvider)());
    final streak = progress.streak.currentOn(today);
    final practicedToday = progress.streak.practicedOn(today);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
      child: Row(
        children: [
          Semantics(
            label: l10n.appTitle,
            image: true,
            child: Image.asset('assets/icon/logo.png', width: 32, height: 32),
          ),
          const SizedBox(width: 16),
          Tooltip(
            message: l10n.streakDays(streak),
            child: Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  color: practicedToday
                      ? const Color(0xFFE0894F)
                      : AppColors.sage.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 4),
                _RollingNumber(streak),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Tooltip(
            message: l10n.totalStars(progress.totalStars),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: AppColors.gold),
                const SizedBox(width: 4),
                _RollingNumber(progress.totalStars),
              ],
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: l10n.settings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
    );
  }
}

/// A number that rolls up to its new value.
class _RollingNumber extends StatelessWidget {
  const _RollingNumber(this.value);

  final int value;

  @override
  Widget build(BuildContext context) => FadeSlideSwitcher(
    direction: AxisDirection.up,
    distance: 0.6,
    child: Text(
      '$value',
      key: ValueKey(value),
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );
}

class _CalibrationBanner extends StatelessWidget {
  const _CalibrationBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.graphic_eq, color: AppColors.teal),
          title: Text(l10n.calibrationTitle),
          subtitle: Text(l10n.calibrationBanner),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/calibration'),
        ),
      ),
    );
  }
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.spa_outlined, color: AppColors.teal),
          title: Text(l10n.practiceHub),
          subtitle: Text(l10n.practiceHubSubtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/practice'),
        ),
      ),
    );
  }
}

class _UnitHeader extends StatelessWidget {
  const _UnitHeader({required this.unit, required this.index});

  final Unit unit;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final letter = String.fromCharCode('A'.codeUnitAt(0) + index);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              AppColors.teal,
              Color.lerp(AppColors.teal, AppColors.sage, 0.6)!,
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.unitLabel(letter).toUpperCase(),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: Colors.white70, letterSpacing: 1.5),
            ),
            Text(
              unit.title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionPath extends StatelessWidget {
  const _SectionPath({
    required this.section,
    required this.rules,
    required this.nextLesson,
    required this.nextKey,
  });

  final Section section;
  final UnlockRules rules;
  final Lesson? nextLesson;
  final GlobalKey nextKey;

  @override
  Widget build(BuildContext context) {
    final earned = section.lessons.fold(0, (s, l) => s + rules.starsFor(l.id));
    final possible = section.lessons.length * 3;
    final unlocked = rules.isSectionOpen(section);
    final testOut = rules.testOutSection == section;
    return Opacity(
      opacity: unlocked || testOut ? 1 : 0.55,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (section.description.isNotEmpty)
                        Text(
                          section.description,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                const Icon(Icons.star_rounded, size: 16, color: AppColors.gold),
                Text(' $earned/$possible'),
              ],
            ),
            const SizedBox(height: 8),
            for (final (i, lesson) in section.lessons.indexed)
              Transform.translate(
                offset: Offset(math.sin(i * 0.9) * 70, 0),
                child: _LessonNode(
                  key: lesson == nextLesson ? nextKey : null,
                  lesson: lesson,
                  section: section,
                  status: rules.status(lesson),
                  stars: rules.starsFor(lesson.id),
                  isNext: lesson == nextLesson,
                  canTestOut: testOut && lesson.isCheckpoint,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LessonNode extends StatelessWidget {
  const _LessonNode({
    required this.lesson,
    required this.section,
    required this.status,
    required this.stars,
    required this.isNext,
    required this.canTestOut,
    super.key,
  });

  final Lesson lesson;
  final Section section;
  final LessonStatus status;
  final int stars;
  final bool isNext;
  final bool canTestOut;

  IconData get _icon {
    if (status == LessonStatus.locked) {
      return canTestOut ? Icons.key_rounded : Icons.lock_outline;
    }
    if (lesson.isCheckpoint) {
      return section.isSong ? Icons.music_note_rounded : Icons.flag_rounded;
    }
    if (section.isSong) return Icons.queue_music_rounded;
    return status == LessonStatus.completed
        ? Icons.check_rounded
        : Icons.circle_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locked = status == LessonStatus.locked;
    final color = switch (status) {
      LessonStatus.completed => AppColors.teal,
      LessonStatus.unlocked => AppColors.sage,
      LessonStatus.locked =>
        canTestOut
            ? AppColors.gold.withValues(alpha: 0.7)
            : Colors.grey.withValues(alpha: 0.4),
    };
    final size = lesson.isCheckpoint ? 76.0 : 64.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Semantics(
            button: true,
            label: l10n.lessonNodeLabel(lesson.title, switch (status) {
              LessonStatus.locked => canTestOut ? l10n.testOut : l10n.locked,
              LessonStatus.unlocked => l10n.lessonOpen,
              LessonStatus.completed => l10n.totalStars(stars),
            }),
            excludeSemantics: true,
            onTap: () => _showDetails(context),
            child: GestureDetector(
              onTap: () => _showDetails(context),
              child: _Pulse(
                active: isNext,
                // Unlocking or completing a lesson changes it smoothly when
                // coming back home.
                child: AnimatedContainer(
                  duration: Motion.of(context, Motion.long),
                  curve: Motion.enter,
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    border: Border.all(
                      color: isNext ? AppColors.gold : Colors.white24,
                      width: isNext ? 4 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: Motion.of(context, Motion.medium),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutBack,
                      ),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      _icon,
                      key: ValueKey(_icon),
                      color: locked && !canTestOut
                          ? Colors.white70
                          : Colors.white,
                      size: size * 0.45,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          if (status == LessonStatus.completed) StarRow(stars: stars),
        ],
      ),
    );
  }

  void _showDetails(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locked = status == LessonStatus.locked;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              section.title,
              style: Theme.of(context).textTheme.labelLarge,
              textAlign: TextAlign.center,
            ),
            Text(
              lesson.isCheckpoint && !section.isSong
                  ? l10n.checkpoint
                  : lesson.title,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (!locked) Center(child: StarRow(stars: stars, size: 32)),
            if (locked)
              Text(
                canTestOut ? l10n.testOutExplanation : l10n.lockedExplanation,
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: locked && !canTestOut
                  ? null
                  : () {
                      Navigator.pop(context);
                      context.push('/lesson/${lesson.id}');
                    },
              child: Text(
                locked
                    ? (canTestOut ? l10n.testOut : l10n.locked)
                    : l10n.startLesson,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gently breathing scale animation for the next lesson.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.active) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(
        begin: 1.0,
        end: 1.08,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}
