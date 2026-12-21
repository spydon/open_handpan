import '../../dsl.dart';
import '../../models.dart';
import '../../song.dart';

// D Kurd 10 indices: 0 D3 (ding) | 1 A3, 2 B♭3, 3 C4, 4 D4, 5 E4, 6 F4,
// 7 G4, 8 A4, 9 C5. `!` = accent, `?` = ghost note, `T` = tak.

// A basic groove reused through the unit: ding, tak, ghost notes.
const _groove = '0! T:1/2 4?:1/2 6 T:1/2 5?:1/2 0! T:1/2 4?:1/2 8 T';

final unitE = Unit(
  id: 'e',
  title: 'Music',
  sections: [
    Section(
      id: 'e1',
      title: 'Melodies & grooves',
      description: 'Combine ding, taks, ghosts and accents into grooves.',
      lessons: [
        lesson('e1.l1', 'Groove foundations', [
          rhythm('0! T 4 T', bpm: 70, repeat: 2, scoreDynamics: true),
          rhythm(
            '0! T:1/2 4?:1/2 6 T',
            bpm: 70,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(_groove, bpm: 70, scoreDynamics: true),
        ]),
        lesson('e1.l2', 'Melody over the groove', [
          rhythm(
            '0! 4:1/2 6:1/2 T T 8! 6:1/2 5:1/2 T T',
            bpm: 72,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0! 8:1/2 7:1/2 6 T:1/2 5?:1/2 4 0! T T',
            bpm: 75,
            scoreDynamics: true,
          ),
          rhythm(_groove, bpm: 78, repeat: 2, scoreDynamics: true),
        ]),
        lesson('e1.l3', 'Call and answer', [
          rhythm(
            '0! 4 6 8 T:1/2 T:1/2 0 - -',
            bpm: 75,
            repeat: 2,
            scoreDynamics: true,
            instruction: 'A melodic call, answered by the shell',
          ),
          rhythm(
            '9! 8 7 6 0! T:1/2 4?:1/2 5? T',
            bpm: 78,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0! 4:1/2 6:1/2 8 9! 8:1/2 6:1/2 5 4?:1/2 3?:1/2 1 0!:2',
            bpm: 80,
            scoreDynamics: true,
          ),
        ]),
        lesson('e1.l4', 'Faster grooves', [
          rhythm(_groove, bpm: 85, repeat: 2, scoreDynamics: true),
          rhythm(
            '0!:1/2 T:1/2 4?:1/2 6:1/2 T:1/2 5?:1/2 0!:1/2 8:1/2',
            bpm: 85,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0! 6:1/3 5:1/3 4:1/3 T T 8! 7:1/3 6:1/3 5:1/3 T T',
            bpm: 80,
            repeat: 2,
            scoreDynamics: true,
          ),
        ]),
        lesson('e1.cp', 'Checkpoint', [
          rhythm(_groove, bpm: 85, repeat: 2, scoreDynamics: true),
          rhythm(
            '0! 4:1/2 6:1/2 8 9! 8:1/2 6:1/2 5 4?:1/2 3?:1/2 1 0!:2',
            bpm: 85,
            scoreDynamics: true,
          ),
          rhythm(
            '0!:1/2 T:1/2 4?:1/2 6:1/2 T:1/2 5?:1/2 0!:1/2 8:1/2',
            bpm: 90,
            repeat: 2,
            scoreDynamics: true,
          ),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'e2',
      title: 'Improvisation',
      description: 'Make up your own music within a few simple rules.',
      lessons: [
        lesson('e2.l1', 'Three notes', [
          const Improvisation(
            allowedNotes: {0, 4, 6},
            noteCount: 6,
            instruction: 'Play 6 notes using only the ding, D4 and F4',
          ),
          const Improvisation(
            allowedNotes: {0, 4, 6},
            noteCount: 8,
            endOn: 0,
            instruction: 'Play 8 notes and end on the ding',
          ),
          const Improvisation(
            allowedNotes: {4, 5, 6},
            noteCount: 8,
            startOn: 4,
            endOn: 4,
            instruction: 'Start and end on D4',
          ),
        ]),
        lesson('e2.l2', 'The D minor chord', [
          const Improvisation(
            allowedNotes: {0, 4, 6, 8},
            noteCount: 8,
            endOn: 0,
            instruction: 'Only chord notes (D, F, A), end on the ding',
          ),
          const Improvisation(
            allowedNotes: {1, 4, 6, 8},
            noteCount: 10,
            startOn: 8,
            endOn: 4,
          ),
          const Improvisation(
            allowedNotes: {0, 1, 4, 6, 8},
            noteCount: 12,
            endOn: 0,
          ),
        ]),
        lesson('e2.l3', 'Low and high', [
          const Improvisation(
            allowedNotes: {0, 1, 2, 3, 4},
            noteCount: 10,
            endOn: 0,
            instruction: 'Stay in the low half',
          ),
          const Improvisation(
            allowedNotes: {5, 6, 7, 8, 9},
            noteCount: 10,
            endOn: 8,
            instruction: 'Stay in the high half',
          ),
          const Improvisation(
            allowedNotes: {0, 2, 4, 6, 8},
            noteCount: 12,
            startOn: 0,
            endOn: 0,
            instruction: 'Left side only, framed by the ding',
          ),
        ]),
        lesson('e2.l4', 'Free melody', [
          const Improvisation(
            allowedNotes: {0, 1, 2, 3, 4, 5, 6, 7, 8, 9},
            noteCount: 12,
            endOn: 0,
            instruction: 'Any notes: tell a short story, come home to the ding',
          ),
          const Improvisation(
            allowedNotes: {0, 3, 4, 5, 6, 7, 8},
            noteCount: 16,
            startOn: 0,
            endOn: 4,
          ),
          const Improvisation(
            allowedNotes: {0, 1, 2, 3, 4, 5, 6, 7, 8, 9},
            noteCount: 20,
            startOn: 0,
            endOn: 0,
          ),
        ]),
        lesson('e2.cp', 'Checkpoint', [
          const Improvisation(
            allowedNotes: {0, 4, 6, 8},
            noteCount: 10,
            endOn: 0,
          ),
          const Improvisation(
            allowedNotes: {5, 6, 7, 8, 9},
            noteCount: 12,
            startOn: 9,
            endOn: 8,
          ),
          const Improvisation(
            allowedNotes: {0, 1, 2, 3, 4, 5, 6, 7, 8, 9},
            noteCount: 20,
            startOn: 0,
            endOn: 0,
          ),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'e3',
      title: 'Endurance & flow',
      description: 'Longer play-alongs: keep the tempo and stay relaxed.',
      lessons: [
        lesson('e3.l1', 'One minute', [
          rhythm(
            '0 4 0 5 0 6 0 5',
            bpm: 70,
            repeat: 9,
            instruction: 'About a minute. Breathe and keep it steady',
          ),
        ]),
        lesson('e3.l2', 'Flowing melody', [
          rhythm('0 4:1/2 6:1/2 8 6 0 5:1/2 4:1/2 3 1', bpm: 75, repeat: 10),
        ]),
        lesson('e3.l3', 'Long groove', [
          rhythm(_groove, bpm: 80, repeat: 16, scoreDynamics: true),
        ]),
        lesson('e3.l4', 'Two minutes', [
          rhythm(
            '0! 4:1/2 6:1/2 8 T 9! 8:1/2 6:1/2 5 T '
            '0! 6:1/2 5:1/2 4 T:1/2 3?:1/2 1 0 T T',
            bpm: 85,
            repeat: 11,
            scoreDynamics: true,
          ),
        ]),
        lesson('e3.cp', 'Checkpoint', [
          rhythm(
            '$_groove '
            '0! 4:1/2 6:1/2 8 T 9! 8:1/2 6:1/2 5 T',
            bpm: 85,
            repeat: 12,
            scoreDynamics: true,
          ),
        ], checkpoint: true),
      ],
    ),
    // "Kurd Tide": an original capstone piece written for this app, in
    // D minor using the whole instrument. It moves from a calm melody (A)
    // to a groove section (B) with taks and ghost notes, and back.
    // A: 0 4 6 8 / 9 8 6 5 / 4 3 1 0 phrases; B: ding + tak grooves.
    songSection(
      const Song(
        id: 'e.song',
        title: 'Kurd Tide',
        description: 'The capstone: melody, groove and dynamics together.',
        bpm: 88,
        scoreDynamics: true,
        phrases: [
          '0! 4 6 8:2 6 5 4',
          '9! 8 6:1/2 5:1/2 4 3:2 1 0',
          '0! 4:1/2 6:1/2 8 9! 8:1/2 6:1/2 5 4:2',
          '3 4 5:1/2 6:1/2 5 4!:2 0 -',
          '0! T:1/2 4?:1/2 6 T:1/2 5?:1/2 0! T:1/2 4?:1/2 8 T',
          '0! T:1/2 4?:1/2 6 T:1/2 5?:1/2 9! 8:1/2 6:1/2 5 T',
          '0!:1/2 T:1/2 4?:1/2 6:1/2 T:1/2 5?:1/2 0!:1/2 8:1/2 '
              '9! 8:1/2 7:1/2 6 4',
          '0! 4 6 8:2 6 5 4',
          '3 4 5:1/2 6:1/2 5 4:1/2 3?:1/2 1 0!:2',
        ],
      ),
    ),
  ],
);
