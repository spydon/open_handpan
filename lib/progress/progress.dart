import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../instrument/instrument_setup.dart';
import 'mistake_stats.dart';
import 'streak.dart';

/// Must be overridden in `main` with an initialised instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider not set'),
);

/// Returns "today". Overridable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

class ProgressState {
  const ProgressState({
    this.stars = const {},
    this.streak = const StreakState(),
    this.stats = const MistakeStats(),
  });

  factory ProgressState.fromJson(Map<String, dynamic> json) => ProgressState(
    stars: Map<String, int>.from(json['stars'] ?? const {}),
    streak: StreakState.fromJson(json['streak'] ?? const {}),
    stats: MistakeStats.fromJson(json['stats'] ?? const {}),
  );

  /// Best star count per lesson id.
  final Map<String, int> stars;
  final StreakState streak;
  final MistakeStats stats;

  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  ProgressState copyWith({
    Map<String, int>? stars,
    StreakState? streak,
    MistakeStats? stats,
  }) => ProgressState(
    stars: stars ?? this.stars,
    streak: streak ?? this.streak,
    stats: stats ?? this.stats,
  );

  Map<String, dynamic> toJson() => {
    'stars': stars,
    'streak': streak.toJson(),
    'stats': stats.toJson(),
  };
}

/// Storage abstraction so progress can later be synced to the cloud.
abstract interface class ProgressRepository {
  ProgressState load(String scaleId);
  Future<void> save(String scaleId, ProgressState state);
}

class SharedPreferencesProgressRepository implements ProgressRepository {
  SharedPreferencesProgressRepository(this.prefs);

  final SharedPreferences prefs;

  String _key(String scaleId) => 'progress.$scaleId';

  /// The streak is about the player, not the instrument, so it is shared by
  /// all scales.
  static const _streakKey = 'streak';

  @override
  ProgressState load(String scaleId) {
    final raw = prefs.getString(_key(scaleId));
    var state = const ProgressState();
    if (raw != null) {
      try {
        state = ProgressState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } on Object {
        // Corrupt data: start over.
      }
    }
    final streak = prefs.getString(_streakKey);
    if (streak != null) {
      try {
        state = state.copyWith(
          streak: StreakState.fromJson(
            jsonDecode(streak) as Map<String, dynamic>,
          ),
        );
      } on Object {
        // Keep the per-scale streak of older versions.
      }
    }
    return state;
  }

  @override
  Future<void> save(String scaleId, ProgressState state) async {
    await prefs.setString(_key(scaleId), jsonEncode(state.toJson()));
    await prefs.setString(_streakKey, jsonEncode(state.streak.toJson()));
  }
}

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) =>
      SharedPreferencesProgressRepository(ref.watch(sharedPreferencesProvider)),
);

/// The id of the player's scale; progress and calibration are stored per id.
final selectedScaleIdProvider = Provider<String>(
  (ref) => ref.watch(instrumentSetupProvider).scaleId,
);

final progressProvider = NotifierProvider<ProgressNotifier, ProgressState>(
  ProgressNotifier.new,
);

class ProgressNotifier extends Notifier<ProgressState> {
  @override
  ProgressState build() {
    ref.onDispose(() => _saveTimer?.cancel());
    return ref
        .watch(progressRepositoryProvider)
        .load(ref.watch(selectedScaleIdProvider));
  }

  Day get _today => Day.fromDateTime(ref.read(clockProvider)());

  Future<void> _persist() => ref
      .read(progressRepositoryProvider)
      .save(ref.read(selectedScaleIdProvider), state);

  /// Stores the result of a lesson. Only improvements of the star count are
  /// kept. Passing a lesson (at least one star) counts for the streak.
  Future<void> completeLesson(String lessonId, int stars) async {
    final best = state.stars[lessonId] ?? 0;
    state = state.copyWith(
      stars: stars > best ? {...state.stars, lessonId: stars} : state.stars,
      streak: stars > 0 ? state.streak.recordPractice(_today) : state.streak,
    );
    await _persist();
  }

  /// Practice hub sessions count for the streak but give no stars.
  Future<void> completePractice() async {
    state = state.copyWith(streak: state.streak.recordPractice(_today));
    await _persist();
  }

  Timer? _saveTimer;

  void recordNote(int note, {required bool missed, int? previous}) {
    state = state.copyWith(
      stats: state.stats.recordNote(note, missed: missed, previous: previous),
    );
    // Save soon, so mistakes survive the app being killed mid-lesson.
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 3), _persist);
  }

  Future<void> flush() {
    _saveTimer?.cancel();
    return _persist();
  }

  Future<void> reset() async {
    state = const ProgressState();
    await _persist();
  }
}
