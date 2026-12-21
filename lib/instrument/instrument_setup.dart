import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../progress/progress.dart';
import 'handpan_scale.dart';
import 'scales/d_kurd.dart';

/// The player's instrument: how many notes it has and how it is turned.
class InstrumentSetup {
  const InstrumentSetup({
    this.noteCount = 10,
    this.orientation = HandpanOrientation.singleTowardsYou,
  });

  factory InstrumentSetup.fromJson(Map<String, dynamic> json) {
    final count = json['noteCount'];
    return InstrumentSetup(
      noteCount: supportedNoteCounts.contains(count) ? count as int : 10,
      orientation: HandpanOrientation.values.firstWhere(
        (o) => o.name == json['orientation'],
        orElse: () => HandpanOrientation.singleTowardsYou,
      ),
    );
  }

  /// Notes including the ding.
  final int noteCount;
  final HandpanOrientation orientation;

  /// Progress and calibration are stored per scale id. The orientation only
  /// changes the drawing, so it is not part of the id.
  String get scaleId => 'd_kurd_$noteCount';

  HandpanScale get scale => dKurd(noteCount, orientation: orientation);

  InstrumentSetup copyWith({int? noteCount, HandpanOrientation? orientation}) =>
      InstrumentSetup(
        noteCount: noteCount ?? this.noteCount,
        orientation: orientation ?? this.orientation,
      );

  Map<String, dynamic> toJson() => {
    'noteCount': noteCount,
    'orientation': orientation.name,
  };
}

final instrumentSetupProvider =
    NotifierProvider<InstrumentSetupNotifier, InstrumentSetup>(
      InstrumentSetupNotifier.new,
    );

class InstrumentSetupNotifier extends Notifier<InstrumentSetup> {
  static const _key = 'instrument';

  @override
  InstrumentSetup build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const InstrumentSetup();
    try {
      return InstrumentSetup.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return const InstrumentSetup();
    }
  }

  Future<void> set(InstrumentSetup setup) async {
    state = setup;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(setup.toJson()));
  }
}

/// The scale (with layout) of the player's instrument.
final currentScaleProvider = Provider<HandpanScale>(
  (ref) => ref.watch(instrumentSetupProvider).scale,
);
