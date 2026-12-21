import '../handpan_scale.dart';

/// Creates the tone fields for a typical zig-zag layout as seen by the
/// player: the lowest field is closest to the player (6 o'clock) and the
/// following notes alternate left/right while moving away from the player
/// (e.g. on a D Kurd, B♭3 is lower left and C4 lower right).
List<HandpanNote> zigZagLayout(int dingMidi, List<int> fieldMidis) {
  final count = fieldMidis.length;
  final step = 360 / count;
  return [
    HandpanNote(index: 0, midi: dingMidi, angle: 0, radius: 0),
    for (var i = 0; i < count; i++)
      HandpanNote(
        index: i + 1,
        midi: fieldMidis[i],
        // 0 -> 180, 1 -> 180+step, 2 -> 180-step, 3 -> 180+2*step, ...
        angle: (180 + (i.isOdd ? 1 : -1) * ((i + 1) ~/ 2) * step) % 360,
        radius: 0.68,
      ),
  ];
}

/// D Kurd 10: D3 | A3 B♭3 C4 D4 E4 F4 G4 A4 C5.
final dKurd10 = HandpanScale(
  id: 'd_kurd_10',
  name: 'D Kurd 10',
  notes: zigZagLayout(50, const [57, 58, 60, 62, 64, 65, 67, 69, 72]),
);

/// All scales known by the app. Only D Kurd 10 is supported for now.
final scaleRegistry = <String, HandpanScale>{dKurd10.id: dKurd10};
