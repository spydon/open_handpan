import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/note_input.dart';
import '../../l10n/app_localizations.dart';
import '../../settings.dart';
import '../../theme.dart';
import '../../widgets/handpan_diagram.dart';
import '../../widgets/mic_status.dart';

/// Shows what the detector hears: the last note, its confidence and the
/// similarity to every note.
class TunerScreen extends ConsumerStatefulWidget {
  const TunerScreen({super.key});

  @override
  ConsumerState<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends ConsumerState<TunerScreen> {
  late final NoteInput _input = ref.read(noteInputProvider);
  StreamSubscription<NoteEvent>? _subscription;
  NoteEvent? _last;
  final List<NoteEvent> _history = [];

  @override
  void initState() {
    super.initState();
    _input.acquire();
    _subscription = _input.events.listen((event) {
      setState(() {
        _last = event;
        _history.insert(0, event);
        if (_history.length > 12) _history.removeLast();
      });
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _input.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scale = ref.watch(currentScaleProvider);
    final tap = ref.watch(settingsProvider).tapInput;
    final last = _last;
    final scores = last?.classification?.scores;
    String name(int note) => note < 0 ? 'tak' : scale[note].name;
    return CalmBackground(
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.tuner)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: MicStatusBanner(input: _input)),
            const SizedBox(height: 8),
            Center(child: LevelMeter(input: _input, width: 240)),
            const SizedBox(height: 16),
            Text(
              last == null ? '–' : name(last.note),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayMedium,
            ),
            if (last != null)
              Text(
                '${last.loudnessDb.toStringAsFixed(1)} dB'
                '${last.classification == null ? '' : ' · ${(last.classification!.confidence * 100).round()}%'}',
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 16),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: HandpanDiagram(
                  scale: scale,
                  showNames: true,
                  onTap: tap ? _input.simulate : null,
                  marks: {
                    if (last != null && last.note >= 0)
                      last.note: FieldMark.heard,
                  },
                ),
              ),
            ),
            if (scores != null) ...[
              const SizedBox(height: 16),
              for (var i = 0; i < scores.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(i < scale.length ? name(i) : 'tak'),
                      ),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: scores[i].clamp(0, 1),
                          minHeight: 8,
                          color: AppColors.teal,
                          backgroundColor: AppColors.sage.withValues(
                            alpha: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final e in _history) Chip(label: Text(name(e.note))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
