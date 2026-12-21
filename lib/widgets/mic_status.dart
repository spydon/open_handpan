import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/note_input.dart';
import '../l10n/app_localizations.dart';
import '../settings.dart';
import '../theme.dart';

/// Shows a hint when the microphone is not available, and a small level
/// meter while listening.
class MicStatusBanner extends ConsumerWidget {
  const MicStatusBanner({required this.input, super.key});

  final NoteInput input;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tap = ref.watch(settingsProvider).tapInput;
    return ValueListenableBuilder(
      valueListenable: input.state,
      builder: (context, state, _) {
        final message = switch (state) {
          MicState.denied => l10n.micDenied,
          MicState.error => l10n.micError,
          _ => null,
        };
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Card(
                  color: AppColors.wrong.withValues(alpha: 0.15),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.mic_off),
                        const SizedBox(width: 12),
                        Expanded(child: Text(message)),
                      ],
                    ),
                  ),
                ),
              ),
            if (state == MicState.listening) LevelMeter(input: input),
            if (tap && state != MicState.listening)
              Text(l10n.tapHint, style: Theme.of(context).textTheme.bodySmall),
          ],
        );
      },
    );
  }
}

class LevelMeter extends StatelessWidget {
  const LevelMeter({required this.input, this.width = 120, super.key});

  final NoteInput input;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: input.level,
      builder: (context, db, _) {
        final value = ((db + 70) / 60).clamp(0.0, 1.0);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mic, size: 16, color: AppColors.sage),
            const SizedBox(width: 6),
            SizedBox(
              width: width,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: AppColors.sage.withValues(alpha: 0.2),
                  color: AppColors.sage,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
