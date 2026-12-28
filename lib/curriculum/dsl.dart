/// Small helpers to write curriculum content compactly.
///
/// Patterns are strings of space separated tokens:
///
/// ```text
/// <note>[!|?][L|R][:<beats>]
/// ```
///
/// - `<note>` is a scale index (`0` = ding), `T` for a tak or `-` for a rest.
/// - `!` marks an accent, `?` a ghost note.
/// - `L`/`R` is the suggested hand (guidance only).
/// - `:<beats>` is the duration in beats (default 1), fractions like `1/3`
///   are allowed.
///
/// Example: `"0!R:1 3?L:0.5 4?R:0.5 T:1 -:1"`.
library;

import 'dart:math' as math;

import 'models.dart';

final _token = RegExp(r'^(T|-|\d+)([!?]?)([LR]?)(?::([\d./]+))?$');

class PatternNote {
  const PatternNote(this.note, this.beats, {this.dynamic, this.hand});

  /// Scale index, [tak], or null for a rest.
  final int? note;
  final double beats;
  final Dynamic? dynamic;
  final Hand? hand;
}

double _parseBeats(String s) {
  if (s.contains('/')) {
    final parts = s.split('/');
    return double.parse(parts[0]) / double.parse(parts[1]);
  }
  return double.parse(s);
}

List<PatternNote> parsePattern(String pattern) {
  return [
    for (final token in pattern.trim().split(RegExp(r'\s+')))
      if (token.isNotEmpty) _parseToken(token),
  ];
}

PatternNote _parseToken(String token) {
  final match = _token.firstMatch(token);
  if (match == null) throw FormatException('Bad pattern token', token);
  final n = match.group(1)!;
  return PatternNote(
    switch (n) {
      'T' => tak,
      '-' => null,
      _ => int.parse(n),
    },
    match.group(4) == null ? 1 : _parseBeats(match.group(4)!),
    dynamic: switch (match.group(2)) {
      '!' => Dynamic.accent,
      '?' => Dynamic.ghost,
      _ => null,
    },
    hand: switch (match.group(3)) {
      'L' => Hand.left,
      'R' => Hand.right,
      _ => null,
    },
  );
}

/// Notes of a pattern without rests and timing, e.g. `notes('0 1 2')`.
List<int> notes(String pattern) => [
  for (final p in parsePattern(pattern))
    if (p.note != null) p.note!,
];

List<Hand>? _hands(List<PatternNote> pattern) {
  final played = pattern.where((p) => p.note != null).toList();
  if (played.every((p) => p.hand == null)) return null;
  return [for (final p in played) p.hand ?? Hand.right];
}

/// Rhythm hits of a pattern, starting at [startBeat].
List<RhythmHit> hits(String pattern, {double startBeat = 0}) {
  var beat = startBeat;
  final result = <RhythmHit>[];
  for (final p in parsePattern(pattern)) {
    if (p.note != null) {
      result.add(
        RhythmHit(
          beat,
          p.note!,
          dynamic: p.dynamic ?? Dynamic.normal,
          hand: p.hand,
        ),
      );
    }
    beat += p.beats;
  }
  return result;
}

/// The pattern without its taks (`T` tokens), for untimed exercises.
String withoutTaks(String pattern) => pattern
    .split(RegExp(r'\s+'))
    .where((t) => t.isNotEmpty && !t.startsWith('T'))
    .join(' ');

/// Total length of a pattern in beats.
double patternBeats(String pattern) =>
    parsePattern(pattern).fold(0, (sum, p) => sum + p.beats);

/// A sequence exercise from a pattern (timing is ignored).
PlaySequence seq(
  String pattern, {
  String? instruction,
  Notation notation = Notation.tab,
  bool hidden = false,
  int previewMs = 0,
}) {
  final parsed = parsePattern(pattern);
  return PlaySequence(
    notes(pattern),
    instruction: instruction,
    notation: notation,
    hidden: hidden,
    previewMs: hidden && previewMs == 0 ? 2500 : previewMs,
    hands: _hands(parsed),
  );
}

/// Memory exercise: shown for [previewMs], then played from memory.
PlaySequence memory(String pattern, {int previewMs = 2500}) => seq(
  pattern,
  hidden: true,
  previewMs: previewMs,
  instruction: 'Memorise the pattern, then play it',
);

/// A rhythm exercise from a pattern. The pattern can be [repeat]ed.
Rhythm rhythm(
  String pattern, {
  required int bpm,
  int repeat = 1,
  int beatsPerBar = 4,
  int beatUnit = 4,
  int windowMs = 120,
  bool scoreDynamics = false,
  String? instruction,
  Notation notation = Notation.tab,
}) {
  final length = patternBeats(pattern);
  return Rhythm(
    bpm: bpm,
    beatsPerBar: beatsPerBar,
    beatUnit: beatUnit,
    windowMs: windowMs,
    scoreDynamics: scoreDynamics,
    countInBeats: beatsPerBar,
    instruction: instruction,
    notation: notation,
    hits: [
      for (var r = 0; r < repeat; r++) ...hits(pattern, startBeat: r * length),
    ],
  );
}

/// [count] FindNote exercises picked from [pool] (deterministic, no
/// immediate repeats).
List<FindNote> findNotes(
  List<int> pool, {
  required int count,
  required int seed,
  Notation notation = Notation.tab,
}) {
  final random = math.Random(seed);
  final result = <FindNote>[];
  int? previous;
  for (var i = 0; i < count; i++) {
    int note;
    do {
      note = pool[random.nextInt(pool.length)];
    } while (pool.length > 1 && note == previous);
    previous = note;
    result.add(FindNote(note, notation: notation));
  }
  return result;
}

/// Ear training exercises: random phrases of [length] notes from [pool].
List<EarTraining> earPhrases(
  List<int> pool, {
  required int count,
  required int length,
  required int seed,
}) {
  final random = math.Random(seed);
  return [
    for (var i = 0; i < count; i++)
      EarTraining([
        for (var j = 0; j < length; j++) pool[random.nextInt(pool.length)],
      ]),
  ];
}

/// A string hash that is the same on every platform (unlike
/// `String.hashCode`), for seeding generated content.
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

/// Shuffles exercises deterministically.
List<T> shuffled<T>(List<T> items, int seed) =>
    [...items]..shuffle(math.Random(seed));

Lesson lesson(
  String id,
  String title,
  List<Exercise> exercises, {
  bool checkpoint = false,
  bool metronome = false,
}) => Lesson(
  id: id,
  title: title,
  exercises: exercises,
  isCheckpoint: checkpoint,
  metronome: metronome,
);
