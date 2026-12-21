import '../handpan_scale.dart';

/// How the instrument is turned in front of the player.
enum HandpanOrientation {
  /// The lowest tone field points straight at the player (6 o'clock).
  singleTowardsYou,

  /// The two lowest tone fields sit on either side of 6 o'clock.
  pairTowardsYou,
}

/// Creates the tone fields for a typical zig-zag layout as seen by the
/// player: the lowest fields are closest to the player (6 o'clock) and the
/// following notes alternate left/right while moving away from the player
/// (e.g. on a D Kurd, B♭3 is on the left and C4 on the right).
List<HandpanNote> zigZagLayout(
  int dingMidi,
  List<int> fieldMidis, {
  HandpanOrientation orientation = HandpanOrientation.singleTowardsYou,
}) {
  final count = fieldMidis.length;
  final step = 360 / count;
  // Single: 0 -> 0, 1 -> +1, 2 -> -1, 3 -> +2, ... steps from 6 o'clock.
  // Pair:   0 -> -0.5, 1 -> +0.5, 2 -> -1.5, 3 -> +1.5, ...
  double offset(int i) => switch (orientation) {
    HandpanOrientation.singleTowardsYou =>
      (i.isOdd ? 1 : -1) * ((i + 1) ~/ 2).toDouble(),
    HandpanOrientation.pairTowardsYou => (i.isOdd ? 1 : -1) * (i ~/ 2 + 0.5),
  };
  return [
    HandpanNote(index: 0, midi: dingMidi, angle: 0, radius: 0),
    for (var i = 0; i < count; i++)
      HandpanNote(
        index: i + 1,
        midi: fieldMidis[i],
        // Angles grow clockwise from 12 o'clock, so +offset is the player's
        // left side.
        angle: (180 + offset(i) * step) % 360,
        radius: 0.68,
      ),
  ];
}

/// The tone fields of a D Kurd 10, from low to high. A D Kurd 9 has the same
/// notes without the top C5.
const _dKurdFields = [57, 58, 60, 62, 64, 65, 67, 69, 72];

/// The note counts (ding included) that are supported.
const supportedNoteCounts = [9, 10];

/// D Kurd 9: D3 | A3 B♭3 C4 D4 E4 F4 G4 A4.
/// D Kurd 10: D3 | A3 B♭3 C4 D4 E4 F4 G4 A4 C5.
HandpanScale dKurd(
  int noteCount, {
  HandpanOrientation orientation = HandpanOrientation.singleTowardsYou,
}) {
  assert(supportedNoteCounts.contains(noteCount));
  return HandpanScale(
    id: 'd_kurd_$noteCount',
    name: 'D Kurd $noteCount',
    notes: zigZagLayout(
      50,
      _dKurdFields.sublist(0, noteCount - 1),
      orientation: orientation,
    ),
  );
}

final dKurd10 = dKurd(10);
final dKurd9 = dKurd(9);
