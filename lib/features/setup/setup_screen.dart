import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../instrument/instrument_setup.dart';
import '../../instrument/scales/d_kurd.dart';
import '../../l10n/app_localizations.dart';
import '../../progress/progress.dart';
import '../../theme.dart';
import '../../widgets/handpan_diagram.dart';
import '../../widgets/motion.dart';

/// Lets the player choose the number of notes and the orientation of their
/// D Kurd. Shown on first launch (followed by calibration) and from settings.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({this.firstLaunch = false, super.key});

  /// Continue to calibration instead of going back.
  final bool firstLaunch;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  late var _setup = ref.read(instrumentSetupProvider);

  Future<void> _done() async {
    await ref.read(instrumentSetupProvider.notifier).set(_setup);
    if (widget.firstLaunch) {
      await ref.read(sharedPreferencesProvider).setBool(onboardedKey, true);
    }
    if (!mounted) return;
    if (widget.firstLaunch) {
      context.go('/calibration');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scale = _setup.scale;
    return CalmBackground(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.setupTitle),
          automaticallyImplyLeading: !widget.firstLaunch,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(l10n.setupIntro, style: text.bodyLarge),
                  const SizedBox(height: 24),
                  Text(l10n.setupNoteCount, style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(l10n.setupNoteCountHint, style: text.bodySmall),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    segments: [
                      for (final count in supportedNoteCounts)
                        ButtonSegment(
                          value: count,
                          label: Text(l10n.setupNotes(count)),
                        ),
                    ],
                    selected: {_setup.noteCount},
                    onSelectionChanged: (selection) => setState(
                      () =>
                          _setup = _setup.copyWith(noteCount: selection.single),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${scale.ding.name} | '
                    '${scale.notes.skip(1).map((n) => n.name).join(' ')}',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  Text(l10n.setupOrientation, style: text.titleMedium),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final orientation in HandpanOrientation.values) ...[
                        if (orientation.index > 0) const SizedBox(width: 12),
                        Expanded(
                          child: _OrientationCard(
                            setup: _setup.copyWith(orientation: orientation),
                            label: switch (orientation) {
                              HandpanOrientation.singleTowardsYou =>
                                l10n.setupSingleTowardsYou,
                              HandpanOrientation.pairTowardsYou =>
                                l10n.setupPairTowardsYou,
                            },
                            selected: _setup.orientation == orientation,
                            onTap: () => setState(
                              () => _setup = _setup.copyWith(
                                orientation: orientation,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (!widget.firstLaunch) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.setupChangeWarning,
                      style: text.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _done,
                    child: Text(
                      widget.firstLaunch ? l10n.setupContinue : l10n.save,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrientationCard extends StatelessWidget {
  const _OrientationCard({
    required this.setup,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final InstrumentSetup setup;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      // The outline grows into the selected one.
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1 : 0),
        duration: Motion.of(context, Motion.medium),
        curve: Motion.enter,
        builder: (context, t, child) => Card(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: Color.lerp(scheme.outlineVariant, AppColors.teal, t)!,
              width: 1 + 2 * t,
            ),
          ),
          child: child,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: ExcludeSemantics(
              child: Column(
                children: [
                  HandpanDiagram(scale: setup.scale, showNames: true),
                  const SizedBox(height: 2),
                  Icon(Icons.person, size: 18, color: scheme.outline),
                  Text(
                    l10n.setupYou,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(label, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
