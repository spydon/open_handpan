/// Attempt/miss counters for notes and note transitions, used by the
/// practice hub to generate exercises for weak spots.
class Counter {
  const Counter({this.attempts = 0, this.misses = 0});

  factory Counter.fromJson(List<dynamic> json) =>
      Counter(attempts: json[0] as int, misses: json[1] as int);

  final int attempts;
  final int misses;

  /// Miss rate with a small prior so rarely played items are not over-ranked.
  double get weakness => (misses + 0.5) / (attempts + 2);

  Counter add({required bool missed}) =>
      Counter(attempts: attempts + 1, misses: misses + (missed ? 1 : 0));

  List<int> toJson() => [attempts, misses];
}

class MistakeStats {
  const MistakeStats({this.notes = const {}, this.transitions = const {}});

  factory MistakeStats.fromJson(Map<String, dynamic> json) => MistakeStats(
    notes: {
      for (final e in (json['notes'] as Map<String, dynamic>? ?? {}).entries)
        int.parse(e.key): Counter.fromJson(e.value),
    },
    transitions: {
      for (final e
          in (json['transitions'] as Map<String, dynamic>? ?? {}).entries)
        e.key: Counter.fromJson(e.value),
    },
  );

  /// Keyed by scale index.
  final Map<int, Counter> notes;

  /// Keyed by `"from-to"` scale indices.
  final Map<String, Counter> transitions;

  static String transitionKey(int from, int to) => '$from-$to';

  MistakeStats recordNote(int note, {required bool missed, int? previous}) {
    final newNotes = Map<int, Counter>.of(notes);
    newNotes[note] = (notes[note] ?? const Counter()).add(missed: missed);
    final newTransitions = Map<String, Counter>.of(transitions);
    if (previous != null && previous != note) {
      final key = transitionKey(previous, note);
      newTransitions[key] = (transitions[key] ?? const Counter()).add(
        missed: missed,
      );
    }
    return MistakeStats(notes: newNotes, transitions: newTransitions);
  }

  /// Notes sorted from weakest to strongest (only notes that were played).
  List<int> weakestNotes() {
    final entries = notes.entries.toList()
      ..sort((a, b) => b.value.weakness.compareTo(a.value.weakness));
    return [for (final e in entries) e.key];
  }

  /// Transitions sorted from weakest to strongest, as `(from, to)` records.
  List<(int, int)> weakestTransitions() {
    final entries = transitions.entries.toList()
      ..sort((a, b) => b.value.weakness.compareTo(a.value.weakness));
    return [
      for (final e in entries)
        (int.parse(e.key.split('-')[0]), int.parse(e.key.split('-')[1])),
    ];
  }

  Map<String, dynamic> toJson() => {
    'notes': {for (final e in notes.entries) '${e.key}': e.value.toJson()},
    'transitions': {
      for (final e in transitions.entries) e.key: e.value.toJson(),
    },
  };
}
