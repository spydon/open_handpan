import 'dart:math' as math;

/// A single tone field (or the ding) of a handpan.
///
/// Notes are referred to everywhere in the app by their [index] within the
/// scale (0 = ding, then the tone fields from lowest to highest), never by
/// their pitch name. This keeps exercises and songs reusable across scales.
class HandpanNote {
  const HandpanNote({
    required this.index,
    required this.midi,
    required this.angle,
    required this.radius,
  });

  /// 0 for the ding, 1..n for tone fields ordered from low to high.
  final int index;

  /// MIDI note number, e.g. 50 for D3.
  final int midi;

  /// Position on the top-down diagram, measured clockwise from 12 o'clock in
  /// degrees. The player sits at 6 o'clock (180°).
  final double angle;

  /// Distance from the centre of the diagram, in the range 0..1.
  final double radius;

  bool get isDing => index == 0;

  /// Equal tempered frequency at A4 = 440 Hz.
  double get frequency => midiToFrequency(midi.toDouble());

  /// Pitch name like `D3` or `B♭3`.
  String get name => midiToName(midi);
}

/// A handpan scale/layout.
class HandpanScale {
  const HandpanScale({
    required this.id,
    required this.name,
    required this.notes,
  });

  final String id;
  final String name;
  final List<HandpanNote> notes;

  HandpanNote get ding => notes.first;
  int get length => notes.length;
  HandpanNote operator [](int index) => notes[index];
}

double midiToFrequency(double midi) =>
    440.0 * math.pow(2, (midi - 69) / 12).toDouble();

double frequencyToMidi(double frequency) =>
    69 + 12 * (math.log(frequency / 440.0) / math.ln2);

const _noteNames = [
  'C', 'C♯', 'D', 'E♭', 'E', 'F', 'F♯', 'G', 'A♭', 'A', 'B♭', 'B', //
];

String midiToName(int midi) => '${_noteNames[midi % 12]}${midi ~/ 12 - 1}';
