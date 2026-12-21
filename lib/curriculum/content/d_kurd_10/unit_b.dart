import '../../dsl.dart';
import '../../models.dart';
import '../../song.dart';

// D Kurd 10 indices: 0 D3 (ding) | 1 A3, 2 B♭3, 3 C4, 4 D4, 5 E4, 6 F4,
// 7 G4, 8 A4, 9 C5. Left side of the instrument (as the player sees it):
// 2 4 6 8, right side: 3 5 7 9, 1 is closest to the player.

final unitB = Unit(
  id: 'b',
  title: 'Coordination',
  sections: [
    Section(
      id: 'b1',
      title: 'Hand independence',
      description: 'Alternate hands and keep a ding pulse under a melody.',
      lessons: [
        lesson('b1.l1', 'Alternating hands', [
          seq('1R 2L 3R 4L', instruction: 'Follow the R and L hints'),
          seq('4L 5R 6L 7R 8L 9R'),
          seq('9R 8L 7R 6L 5R 4L'),
          rhythm('0R 4L 0R 6L', bpm: 60, repeat: 2),
          rhythm('4L 5R 4L 5R', bpm: 65, repeat: 2),
          rhythm('1R 2L 3R 4L 5R 6L 7R 8L', bpm: 70),
        ]),
        lesson('b1.l2', 'Ding pulse', [
          rhythm(
            '0L 3R 0L 5R 0L 7R 0L 5R',
            bpm: 60,
            instruction: 'Left hand keeps the ding, right hand sings',
          ),
          rhythm('0L 5R 0L 7R 0L 9R 0L 7R', bpm: 65),
          rhythm('0L 3R:1/2 5R:1/2 0L 7R', bpm: 60, repeat: 2),
          rhythm('0L 9R:1/2 7R:1/2 0L 5R', bpm: 65, repeat: 2),
        ]),
        lesson('b1.l3', 'Off-beat pulse', [
          rhythm(
            '3R 0L 5R 0L 7R 0L 5R 0L',
            bpm: 65,
            instruction: 'Now the ding answers the melody',
          ),
          rhythm(
            '3R:1/2 0L:1/2 5R:1/2 0L:1/2 7R:1/2 0L:1/2 5R:1/2 0L:1/2',
            bpm: 60,
            repeat: 2,
          ),
          rhythm(
            '9R:1/2 0L:1/2 7R:1/2 0L:1/2 5R:1/2 0L:1/2 3R:1/2 0L:1/2',
            bpm: 65,
            repeat: 2,
          ),
        ]),
        lesson('b1.l4', 'Two voices', [
          rhythm('0L 3R 5R 7R 0L 9R 7R 5R', bpm: 70, repeat: 2),
          rhythm('0L 7R 5R 3R 0L 1R 3R 5R', bpm: 70, repeat: 2),
          rhythm('0L 3R:1/2 5R:1/2 7R 9R 0L 7R:1/2 5R:1/2 3R -', bpm: 75),
          rhythm('0L 7R 0L 9R 0L 7R:1/2 5R:1/2 3R 1R', bpm: 75),
        ]),
        lesson('b1.cp', 'Checkpoint', [
          seq('1R 2L 3R 4L 5R 6L 7R 8L 9R'),
          rhythm('0L 3R 0L 5R 0L 7R 0L 5R', bpm: 70),
          rhythm(
            '3R:1/2 0L:1/2 5R:1/2 0L:1/2 7R:1/2 0L:1/2 5R:1/2 0L:1/2',
            bpm: 65,
            repeat: 2,
          ),
          rhythm('0L 3R 5R 7R 0L 9R 7R 5R', bpm: 75, repeat: 2),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'b2',
      title: 'Cross-body reach',
      description: 'Big jumps across the instrument, accurately and in time.',
      lessons: [
        lesson('b2.l1', 'Across the middle', [
          seq('2 3 2 3', instruction: 'Hop from the left side to the right'),
          seq('4 5 4 5'),
          seq('6 7 6 7'),
          seq('2 5 4 7 6 9'),
          seq('9 6 7 4 5 2'),
        ]),
        lesson('b2.l2', 'Octaves', [
          seq('0 4 0 4', instruction: 'D3 to D4: the ding and its octave'),
          seq('1 8 1 8', instruction: 'A3 to A4'),
          seq('3 9 3 9', instruction: 'C4 to C5'),
          seq('0 4 1 8 3 9'),
          seq('9 3 8 1 4 0'),
        ]),
        lesson('b2.l3', 'Far corners', [
          seq('1 9 1 9'),
          seq('1 8 2 9'),
          seq('0 9 0 1'),
          seq('2 9 3 8'),
          seq('1 9 2 8 3 7 4 6 5'),
          memory('1 9 2 8'),
        ]),
        lesson('b2.l4', 'Jumps in time', [
          rhythm('1 9 1 9', bpm: 60, repeat: 2),
          rhythm('0 4 1 8 3 9 0 -', bpm: 65),
          rhythm('1 8 2 9 1 8 2 9', bpm: 70),
          rhythm('1:1/2 9:1/2 2:1/2 8:1/2 3:1/2 7:1/2 4', bpm: 65, repeat: 2),
        ]),
        lesson('b2.cp', 'Checkpoint', [
          seq('0 4 1 8 3 9'),
          seq('1 9 2 8 3 7 4 6 5'),
          rhythm('1 8 2 9 1 8 2 9', bpm: 75),
          rhythm('1:1/2 9:1/2 2:1/2 8:1/2 3:1/2 7:1/2 4', bpm: 70, repeat: 2),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'b3',
      title: 'Doubles & rolls',
      description: 'Fast repeated notes and rolls, step by step faster.',
      lessons: [
        lesson('b3.l1', 'Doubles', [
          rhythm(
            '4R:1/2 4L:1/2 5R:1/2 5L:1/2 6R:1/2 6L:1/2 5R:1/2 5L:1/2',
            bpm: 60,
            instruction: 'Two even strikes per note, right then left',
          ),
          rhythm(
            '0R:1/2 0L:1/2 4R:1/2 4L:1/2 0R:1/2 0L:1/2 6R:1/2 6L:1/2',
            bpm: 60,
          ),
          rhythm(
            '1R:1/2 1L:1/2 2R:1/2 2L:1/2 3R:1/2 3L:1/2 4R:1/2 4L:1/2',
            bpm: 65,
          ),
        ]),
        lesson('b3.l2', 'Neighbour rolls', [
          rhythm(
            '4L:1/2 5R:1/2 4L:1/2 5R:1/2 4L:1/2 5R:1/2 4L',
            bpm: 60,
            repeat: 2,
          ),
          rhythm(
            '6L:1/2 7R:1/2 6L:1/2 7R:1/2 8L:1/2 9R:1/2 8L',
            bpm: 60,
            repeat: 2,
          ),
          rhythm(
            '2L:1/4 3R:1/4 2L:1/4 3R:1/4 4L:1/4 5R:1/4 4L:1/4 5R:1/4 0 -',
            bpm: 60,
            repeat: 2,
          ),
        ]),
        lesson('b3.l3', 'Speed ladder', [
          rhythm(
            '4R:1/2 4L:1/2 5R:1/2 5L:1/2 6R:1/2 6L:1/2 8R:1/2 8L:1/2',
            bpm: 70,
          ),
          rhythm(
            '4R:1/2 4L:1/2 5R:1/2 5L:1/2 6R:1/2 6L:1/2 8R:1/2 8L:1/2',
            bpm: 80,
          ),
          rhythm(
            '4R:1/2 4L:1/2 5R:1/2 5L:1/2 6R:1/2 6L:1/2 8R:1/2 8L:1/2',
            bpm: 90,
          ),
          rhythm(
            '4R:1/2 4L:1/2 5R:1/2 5L:1/2 6R:1/2 6L:1/2 8R:1/2 8L:1/2',
            bpm: 100,
          ),
        ]),
        lesson('b3.l4', 'Fast rolls', [
          rhythm(
            '0 4L:1/4 5R:1/4 6L:1/4 5R:1/4 0 6L:1/4 7R:1/4 8L:1/4 7R:1/4',
            bpm: 60,
            repeat: 2,
          ),
          rhythm(
            '1R:1/4 2L:1/4 3R:1/4 4L:1/4 5R:1/4 6L:1/4 7R:1/4 8L:1/4 9 -',
            bpm: 60,
            repeat: 2,
          ),
          rhythm('0 4R:1/4 4L:1/4 5R:1/4 5L:1/4 6 -', bpm: 70, repeat: 2),
        ]),
        lesson('b3.cp', 'Checkpoint', [
          rhythm(
            '4R:1/2 4L:1/2 5R:1/2 5L:1/2 6R:1/2 6L:1/2 8R:1/2 8L:1/2',
            bpm: 90,
          ),
          rhythm(
            '2L:1/4 3R:1/4 2L:1/4 3R:1/4 4L:1/4 5R:1/4 4L:1/4 5R:1/4 0 -',
            bpm: 65,
            repeat: 2,
          ),
          rhythm(
            '1R:1/4 2L:1/4 3R:1/4 4L:1/4 5R:1/4 6L:1/4 7R:1/4 8L:1/4 9 -',
            bpm: 65,
            repeat: 2,
          ),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'b4',
      title: 'Memory',
      description: 'See a pattern, then play it from memory.',
      lessons: [
        lesson('b4.l1', 'Short patterns', [
          memory('0 4 6'),
          memory('4 5 6'),
          memory('0 8 6'),
          memory('1 3 5'),
          memory('9 7 5'),
          memory('0 4 6 8'),
        ]),
        lesson('b4.l2', 'Four and five notes', [
          memory('0 4 6 5', previewMs: 3000),
          memory('1 2 3 4 5', previewMs: 3000),
          memory('0 6 5 4 3', previewMs: 3000),
          memory('8 6 7 5 4', previewMs: 3000),
          memory('0 1 4 6 8', previewMs: 3000),
        ]),
        lesson('b4.l3', 'Longer phrases', [
          memory('0 4 6 5 4 3', previewMs: 3500),
          memory('1 3 2 4 3 5', previewMs: 3500),
          memory('9 8 7 6 4 0', previewMs: 3500),
          memory('0 8 7 6 5 6 4', previewMs: 4000),
          memory('4 6 8 9 8 6 4', previewMs: 4000),
        ]),
        lesson('b4.l4', 'Quick glance', [
          memory('0 4 6 5', previewMs: 1800),
          memory('1 3 5 7', previewMs: 1800),
          memory('0 6 5 4 3', previewMs: 2200),
          memory('0 1 4 6 5 4 3', previewMs: 3000),
          memory('9 7 8 6 7 5 4', previewMs: 3000),
        ]),
        lesson('b4.cp', 'Checkpoint', [
          memory('0 4 6 8', previewMs: 2000),
          memory('0 6 5 4 3', previewMs: 2500),
          memory('1 3 2 4 3 5', previewMs: 3000),
          memory('0 8 7 6 5 6 4', previewMs: 3500),
          memory('4 6 8 9 8 6 4 0', previewMs: 4000),
        ], checkpoint: true),
      ],
    ),
    // "Ode to Joy" (Beethoven, 1824), arranged in C major so it fits the
    // D Kurd: C4=3 D4=4 E4=5 F4=6 G4=7. Original (in C):
    //   E E F G | G F E D | C C D E | E. D D  (phrases 1 + 2)
    //   E E F G | G F E D | C C D E | D. C C  (phrases 3 + 4, again 7 + 8)
    //   D D E C | D E/F/ E C | D E/F/ E D | C D G, (bridge, phrases 5 + 6)
    // The long notes at the end of phrases are shortened and the ding fills
    // the space, and the low G of the bridge is replaced by the ding. Each
    // hand plays the notes on its side (left: D F, right: C E G).
    songSection(
      const Song(
        id: 'b.song',
        title: 'Ode to Joy',
        description: 'Each hand plays its side; the ding closes phrases.',
        bpm: 84,
        phrases: [
          '5R 5R 6L 7R 7R 6L 5R 4L',
          '3R 3R 4L 5R 5R:3/2 4L:1/2 4L 0R',
          '5R 5R 6L 7R 7R 6L 5R 4L',
          '3R 3R 4L 5R 4L:3/2 3R:1/2 3R 0L',
          '4L 4L 5R 3R 4L 5R:1/2 6L:1/2 5R 3R',
          '4L 5R:1/2 6L:1/2 5R 4L 3R 4L 0R:2',
          '5R 5R 6L 7R 7R 6L 5R 4L',
          '3R 3R 4L 5R 4L:3/2 3R:1/2 3R 0L',
        ],
      ),
    ),
  ],
);
