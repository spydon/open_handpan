import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../progress/progress.dart';

/// What the app learned about the player's instrument and room.
class CalibrationProfile {
  const CalibrationProfile({
    required this.scaleId,
    required this.centsOffsets,
    required this.templates,
    required this.templateWindow,
    required this.sampleRate,
    this.takTemplate,
    this.noiseFloorDb = -60,
    this.normalLevelDb = -25,
  });

  factory CalibrationProfile.fromJson(Map<String, dynamic> json) =>
      CalibrationProfile(
        scaleId: json['scaleId'],
        centsOffsets: [
          for (final c in json['centsOffsets']) (c as num).toDouble(),
        ],
        templates: [
          for (final t in json['templates'])
            t == null ? null : Float64List.fromList(_doubles(t)),
        ],
        templateWindow: json['templateWindow'],
        sampleRate: (json['sampleRate'] as num).toDouble(),
        takTemplate: json['takTemplate'] == null
            ? null
            : Float64List.fromList(_doubles(json['takTemplate'])),
        noiseFloorDb: (json['noiseFloorDb'] as num).toDouble(),
        normalLevelDb: (json['normalLevelDb'] as num).toDouble(),
      );

  static List<double> _doubles(List<dynamic> list) => [
    for (final v in list) (v as num).toDouble(),
  ];

  final String scaleId;

  /// Per note (by scale index): deviation from equal temperament (A4=440).
  final List<double> centsOffsets;

  /// Per note: recorded feature vector, or null if not captured.
  final List<Float64List?> templates;

  /// Analysis window length the templates were recorded with.
  final int templateWindow;
  final double sampleRate;
  final Float64List? takTemplate;
  final double noiseFloorDb;

  /// Typical loudness of a normal strike.
  final double normalLevelDb;

  /// Reference tuning estimated from the median offset, e.g. 432 or 440.
  double get referenceA4 {
    final sorted = [...centsOffsets]..sort();
    final median = sorted.isEmpty ? 0.0 : sorted[sorted.length ~/ 2];
    return 440 * math.pow(2, median / 1200).toDouble();
  }

  Map<String, dynamic> toJson() => {
    'scaleId': scaleId,
    'centsOffsets': centsOffsets,
    'templates': [for (final t in templates) t?.toList()],
    'templateWindow': templateWindow,
    'sampleRate': sampleRate,
    'takTemplate': takTemplate?.toList(),
    'noiseFloorDb': noiseFloorDb,
    'normalLevelDb': normalLevelDb,
  };
}

final calibrationProvider =
    NotifierProvider<CalibrationNotifier, CalibrationProfile?>(
      CalibrationNotifier.new,
    );

class CalibrationNotifier extends Notifier<CalibrationProfile?> {
  String get _key => 'calibration.${ref.read(selectedScaleIdProvider)}';

  @override
  CalibrationProfile? build() {
    ref.watch(selectedScaleIdProvider);
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return null;
    try {
      return CalibrationProfile.fromJson(jsonDecode(raw));
    } on Object {
      return null;
    }
  }

  Future<void> save(CalibrationProfile profile) async {
    state = profile;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(profile.toJson()));
  }

  Future<void> clear() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}
