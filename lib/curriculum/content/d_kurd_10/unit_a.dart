import '../../dsl.dart';
import '../../models.dart';
import '../../song.dart';

// D Kurd 10 indices: 0 D3 (ding) | 1 A3, 2 B♭3, 3 C4, 4 D4, 5 E4, 6 F4,
// 7 G4, 8 A4, 9 C5.

const _all = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

final unitA = Unit(
  id: 'a',
  title: 'Foundations',
  sections: [
    Section(
      id: 'a1',
      title: 'Meet your handpan',
      description: 'Find the ding and every tone field.',
      lessons: [
        lesson('a1.l1', 'The ding', [
          const FindNote(0, instruction: 'Strike the ding, the centre note'),
          const FindNote(0, instruction: 'Again, let it ring'),
          const FindNote(1, instruction: 'Now the field closest to you'),
          ...findNotes([0, 1], count: 6, seed: 11),
        ]),
        lesson('a1.l2', 'Low fields', [
          const FindNote(2),
          const FindNote(3),
          ...findNotes([0, 1, 2, 3], count: 8, seed: 12),
        ]),
        lesson('a1.l3', 'Middle fields', [
          const FindNote(4),
          const FindNote(5),
          const FindNote(6),
          ...findNotes([0, 4, 5, 6], count: 8, seed: 13),
        ]),
        lesson('a1.l4', 'High fields', [
          const FindNote(7),
          const FindNote(8),
          const FindNote(9),
          ...findNotes([0, 7, 8, 9], count: 8, seed: 14),
        ]),
        lesson('a1.l5', 'All around', findNotes(_all, count: 12, seed: 15)),
        lesson(
          'a1.cp',
          'Checkpoint',
          findNotes(_all, count: 14, seed: 16),
          checkpoint: true,
        ),
      ],
    ),
    Section(
      id: 'a2',
      title: 'The scale',
      description: 'Walk up and down the D Kurd scale.',
      lessons: [
        lesson('a2.l1', 'Up from the ding', [
          seq('0 1 2'),
          seq('0 1 2 3'),
          seq('1 2 3 4'),
          seq('0 1 2 3 4'),
          seq('2 3 4 5'),
          seq('3 4 5 6'),
        ]),
        lesson('a2.l2', 'And back down', [
          seq('4 3 2 1'),
          seq('5 4 3 2'),
          seq('6 5 4 3'),
          seq('4 3 2 1 0'),
          seq('7 6 5 4'),
          seq('9 8 7 6'),
        ]),
        lesson('a2.l3', 'The whole scale', [
          seq('0 1 2 3 4 5'),
          seq('5 6 7 8 9'),
          seq('0 1 2 3 4 5 6 7 8 9'),
          seq('9 8 7 6 5 4 3 2 1 0'),
          seq('0 1 2 3 4 5 6 7 8 9 8 7 6 5 4 3 2 1 0'),
        ]),
        lesson('a2.l4', 'Zig-zag', [
          seq(
            '2 4 6 8',
            instruction: 'The left side: every other note going up',
          ),
          seq('3 5 7 9', instruction: 'The right side'),
          seq('1 2 3 4 5', instruction: 'Up the scale, hopping side to side'),
          seq('8 6 4 2'),
          seq('9 7 5 3'),
          seq('1 2 3 4 5 6 7 8 9'),
        ]),
        lesson('a2.cp', 'Checkpoint', [
          seq('0 1 2 3 4'),
          seq('9 8 7 6 5'),
          seq('2 4 6 8'),
          seq('3 5 7 9'),
          seq('0 1 2 3 4 5 6 7 8 9'),
          seq('9 8 7 6 5 4 3 2 1 0'),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'a3',
      title: 'Patterns',
      description: 'Pairs, thirds, the D minor chord and first motifs.',
      lessons: [
        lesson('a3.l1', 'Neighbours', [
          seq('1 2 1 2'),
          seq('2 3 2 3'),
          seq('3 4 3 4'),
          seq('4 5 4 5'),
          seq('5 6 5 6'),
          seq('1 2 2 3 3 4 4 5'),
        ]),
        lesson('a3.l2', 'Thirds', [
          seq('1 3'),
          seq('2 4'),
          seq('1 3 2 4'),
          seq('1 3 2 4 3 5 4 6'),
          seq('9 7 8 6 7 5 6 4'),
        ]),
        lesson('a3.l3', 'The D minor chord', [
          seq('4 6 8', instruction: 'D – F – A: the D minor chord'),
          seq('0 4 6 8'),
          seq('8 6 4 0'),
          seq('0 4 6 8 6 4 0'),
          seq('1 4 6', instruction: 'Same chord, different order'),
          seq('0 1 4 6 8'),
        ]),
        lesson('a3.l4', 'First motifs', [
          seq('0 4 5 6'),
          seq('0 6 5 4'),
          seq('0 4 6 5 4'),
          seq('0 1 4 6 5 4 3'),
          seq('0 8 7 6 5 6 4'),
        ]),
        lesson('a3.cp', 'Checkpoint', [
          seq('1 2 2 3 3 4'),
          seq('1 3 2 4 3 5'),
          seq('0 4 6 8'),
          seq('8 6 4 0'),
          seq('0 4 6 5 4'),
          seq('0 1 4 6 5 4 3'),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'a4',
      title: 'Rhythm basics',
      description: 'Play in time with the pulse.',
      lessons: [
        // Progress is stored by lesson id, so the ids stay with their content
        // rather than following the order.
        lesson('a4.l1', 'Steady ding', [
          rhythm(
            '0 0 0 0',
            bpm: 60,
            repeat: 2,
            instruction: 'Strike the ding on every beat',
          ),
          rhythm('0 0 0 0', bpm: 70, repeat: 2),
          rhythm('4 4 4 4', bpm: 70, repeat: 2),
        ], metronome: true),
        lesson('a4.l5', 'Steady fields', [
          rhythm(
            '4 4 4 4 5 5 5 5',
            bpm: 60,
            instruction: 'Same pulse, now moving to a new field',
          ),
          rhythm('0 0 4 4', bpm: 60, repeat: 2),
          rhythm('4 4 5 5 6 6 5 5', bpm: 65),
          rhythm('0 0 6 6 0 0 4 4', bpm: 70),
        ], metronome: true),
        lesson('a4.l2', 'Ding and field', [
          rhythm('0 4 0 4', bpm: 60, repeat: 2),
          rhythm('0 4 0 5', bpm: 65, repeat: 2),
          rhythm('0 4 0 6 0 5 0 4', bpm: 70),
        ], metronome: true),
        lesson('a4.l6', 'A note on every beat', [
          rhythm('4 5 6 5', bpm: 60, repeat: 2),
          rhythm('0 4 5 6', bpm: 65, repeat: 2),
          rhythm('1 2 3 4 5 4 3 2', bpm: 65),
          rhythm('0 4 6 8 0 8 6 4', bpm: 70),
        ], metronome: true),
        lesson('a4.l3', 'Half notes and rests', [
          rhythm('0:2 4:2', bpm: 70, repeat: 2),
          rhythm('0 4 -:2', bpm: 70, repeat: 2),
          rhythm('0:2 4 5 6:2 -:2', bpm: 70),
        ], metronome: true),
        lesson('a4.l7', 'Keep the pulse', [
          rhythm(
            '0 0 0 0',
            bpm: 60,
            repeat: 2,
            instruction: 'Only a count-in now: keep the pulse yourself',
          ),
          rhythm('0 4 0 5', bpm: 65, repeat: 2),
          rhythm('0 4 5 6 0 6 5 4', bpm: 70),
        ]),
        lesson('a4.l8', 'Feel the silence', [
          rhythm(
            '0 - 4 -',
            bpm: 65,
            repeat: 2,
            instruction: 'Count the rests: they are as long as the notes',
          ),
          rhythm('0 4 5 -', bpm: 70, repeat: 2),
          rhythm('0 - 4 5 0 - 6 -', bpm: 70),
          rhythm('0:2 - 4 0:2 6 -', bpm: 70),
        ]),
        lesson('a4.l4', 'Eighth notes', [
          rhythm(
            '0 0 0:1/2 0:1/2 0',
            bpm: 50,
            repeat: 2,
            instruction: 'Two even strikes in one beat: count "three-and"',
          ),
          rhythm('0 0:1/2 0:1/2 0 0:1/2 0:1/2', bpm: 50, repeat: 2),
          rhythm('0 4:1/2 4:1/2 0 -', bpm: 50, repeat: 2),
          rhythm('0 4:1/2 4:1/2 0 5:1/2 5:1/2', bpm: 55, repeat: 2),
        ]),
        lesson('a4.l9', 'Long and short', [
          rhythm(
            '0:2 4:1/2 5:1/2 6',
            bpm: 60,
            repeat: 2,
            instruction: 'Half notes, quarters and eighths together',
          ),
          rhythm('0 4 5:1/2 6:1/2 -', bpm: 65, repeat: 2),
          rhythm('0:2 4 5 0 6:1/2 5:1/2 4:2', bpm: 65),
          rhythm('0 4:1/2 5:1/2 6:2 0 6:1/2 5:1/2 4 -', bpm: 70),
        ]),
        lesson('a4.cp', 'Checkpoint', [
          rhythm('0 4 0 5', bpm: 70, repeat: 2),
          rhythm('0:2 4 5 6:2 -:2', bpm: 70),
          rhythm('0 4:1/2 4:1/2 0 5:1/2 5:1/2', bpm: 60, repeat: 2),
        ], checkpoint: true),
      ],
    ),
    songSection(
      const Song(
        id: 'a.song',
        title: 'Hot Cross Buns',
        description: 'Your first song: three notes, steady beat.',
        bpm: 80,
        phrases: [
          '8 7 6:2',
          '8 7 6:2',
          '6:1/2 6:1/2 6:1/2 6:1/2 7:1/2 7:1/2 7:1/2 7:1/2',
          '8 7 6:2',
        ],
      ),
    ),
  ],
);
