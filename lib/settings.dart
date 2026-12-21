import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'progress/progress.dart';

class Settings {
  const Settings({
    this.exampleSounds = true,
    this.countInSound = true,
    this.inputLatencyMs = 80,
    this.tapInput = kDebugMode,
  });

  factory Settings.fromJson(Map<String, dynamic> json) => Settings(
    exampleSounds: json['exampleSounds'] ?? true,
    countInSound: json['countInSound'] ?? true,
    inputLatencyMs: json['inputLatencyMs'] ?? 80,
    tapInput: json['tapInput'] ?? kDebugMode,
  );

  /// Allow the phone to play "hear example" sounds.
  final bool exampleSounds;

  /// Play audible clicks during the count-in of rhythm exercises.
  final bool countInSound;

  /// How much later the microphone hears a hit than it happened. Subtracted
  /// from detected onset times in rhythm exercises.
  final int inputLatencyMs;

  /// Allow tapping the handpan diagram to simulate playing (for testing).
  final bool tapInput;

  Settings copyWith({
    bool? exampleSounds,
    bool? countInSound,
    int? inputLatencyMs,
    bool? tapInput,
  }) => Settings(
    exampleSounds: exampleSounds ?? this.exampleSounds,
    countInSound: countInSound ?? this.countInSound,
    inputLatencyMs: inputLatencyMs ?? this.inputLatencyMs,
    tapInput: tapInput ?? this.tapInput,
  );

  Map<String, dynamic> toJson() => {
    'exampleSounds': exampleSounds,
    'countInSound': countInSound,
    'inputLatencyMs': inputLatencyMs,
    'tapInput': tapInput,
  };
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<Settings> {
  static const _key = 'settings';

  @override
  Settings build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const Settings();
    try {
      return Settings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return const Settings();
    }
  }

  void update(Settings Function(Settings) change) {
    state = change(state);
    ref.read(sharedPreferencesProvider).setString(_key, jsonEncode(state));
  }
}
