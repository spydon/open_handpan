import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/note_input.dart';
import '../../l10n/app_localizations.dart';
import '../../progress/progress.dart';
import '../../settings.dart';
import '../../theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final scale = ref.watch(currentScaleProvider);
    return CalmBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settings)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.album_outlined),
                title: Text(l10n.instrument),
                subtitle: Text(scale.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/setup'),
              ),
            ),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(l10n.exampleSounds),
                    subtitle: Text(l10n.exampleSoundsSubtitle),
                    value: settings.exampleSounds,
                    onChanged: (v) =>
                        notifier.update((s) => s.copyWith(exampleSounds: v)),
                  ),
                  SwitchListTile(
                    title: Text(l10n.countInSound),
                    subtitle: Text(l10n.countInSoundSubtitle),
                    value: settings.countInSound,
                    onChanged: (v) =>
                        notifier.update((s) => s.copyWith(countInSound: v)),
                  ),
                  SwitchListTile(
                    title: Text(l10n.tapInput),
                    subtitle: Text(l10n.tapInputSubtitle),
                    value: settings.tapInput,
                    onChanged: (v) =>
                        notifier.update((s) => s.copyWith(tapInput: v)),
                  ),
                  ListTile(
                    title: Text(l10n.sensitivity),
                    subtitle: Text(l10n.sensitivitySubtitle),
                  ),
                  Slider(
                    value: settings.sensitivity,
                    divisions: 10,
                    label: '${(settings.sensitivity * 100).round()}%',
                    onChanged: (v) =>
                        notifier.update((s) => s.copyWith(sensitivity: v)),
                  ),
                  ListTile(
                    title: Text(l10n.inputLatency),
                    subtitle: Text(
                      l10n.inputLatencySubtitle(settings.inputLatencyMs),
                    ),
                  ),
                  Slider(
                    value: settings.inputLatencyMs.toDouble(),
                    max: 300,
                    divisions: 30,
                    label: '${settings.inputLatencyMs} ms',
                    onChanged: (v) => notifier.update(
                      (s) => s.copyWith(inputLatencyMs: v.round()),
                    ),
                  ),
                ],
              ),
            ),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.graphic_eq),
                    title: Text(l10n.recalibrate),
                    onTap: () => context.push('/calibration'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.hearing),
                    title: Text(l10n.tuner),
                    subtitle: Text(l10n.tunerSubtitle),
                    onTap: () => context.push('/tuner'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restart_alt),
                    title: Text(l10n.resetProgress),
                    onTap: () => _confirmReset(context, ref),
                  ),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(l10n.appTitle),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: l10n.appTitle,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final reset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.resetProgress),
        content: Text(l10n.resetProgressConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.reset),
          ),
        ],
      ),
    );
    if (reset == true) await ref.read(progressProvider.notifier).reset();
  }
}
