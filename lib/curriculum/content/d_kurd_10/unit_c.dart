import '../../dsl.dart';
import '../../models.dart';
import '../../song.dart';

// D Kurd 10 indices: 0 D3 (ding) | 1 A3, 2 B♭3, 3 C4, 4 D4, 5 E4, 6 F4,
// 7 G4, 8 A4, 9 C5. `!` = accent, `?` = ghost note, `T` = tak.

final unitC = Unit(
  id: 'c',
  title: 'Sound & touch',
  sections: [
    Section(
      id: 'c1',
      title: 'Dynamics',
      description: 'Control loud and soft, and place accents.',
      lessons: [
        lesson('c1.l1', 'Loud and soft', [
          rhythm(
            '0! 0 0 0',
            bpm: 60,
            repeat: 2,
            scoreDynamics: true,
            instruction: 'Play the marked note clearly louder',
          ),
          rhythm('4! 4 4 4', bpm: 60, repeat: 2, scoreDynamics: true),
          rhythm('0! 4 5 6', bpm: 65, repeat: 2, scoreDynamics: true),
        ]),
        lesson('c1.l2', 'Moving accents', [
          rhythm('0 0! 0 0', bpm: 60, repeat: 2, scoreDynamics: true),
          rhythm('0 0 0! 0', bpm: 60, repeat: 2, scoreDynamics: true),
          rhythm('0 0 0 0!', bpm: 60, repeat: 2, scoreDynamics: true),
          rhythm('0! 4 0 5! 0 6 0! 5', bpm: 65, scoreDynamics: true),
        ]),
        lesson('c1.l3', 'Accents in melodies', [
          rhythm(
            '4! 5 6 8! 6 5',
            bpm: 65,
            beatsPerBar: 3,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm('0! 4 6 8 9! 8 6 4', bpm: 70, scoreDynamics: true),
          rhythm(
            '0! 4:1/2 5:1/2 6 - 5! 4:1/2 3:1/2 4 -',
            bpm: 65,
            repeat: 2,
            scoreDynamics: true,
          ),
        ]),
        lesson('c1.l4', 'Eighth note accents', [
          rhythm(
            '4!:1/2 5:1/2 6:1/2 5:1/2 4!:1/2 5:1/2 6:1/2 5:1/2',
            bpm: 65,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0!:1/2 4:1/2 4:1/2 0!:1/2 4:1/2 4:1/2 0!:1/2 4:1/2',
            bpm: 65,
            repeat: 2,
            scoreDynamics: true,
            instruction: 'Accents every three eighths: 3 + 3 + 2',
          ),
          rhythm(
            '0!:1/2 6:1/2 5:1/2 0!:1/2 6:1/2 5:1/2 0!:1/2 8:1/2',
            bpm: 70,
            repeat: 2,
            scoreDynamics: true,
          ),
        ]),
        lesson('c1.cp', 'Checkpoint', [
          rhythm('0! 4 0 5! 0 6 0! 5', bpm: 70, scoreDynamics: true),
          rhythm('0! 4 6 8 9! 8 6 4', bpm: 75, scoreDynamics: true),
          rhythm(
            '0!:1/2 4:1/2 4:1/2 0!:1/2 4:1/2 4:1/2 0!:1/2 4:1/2',
            bpm: 70,
            repeat: 2,
            scoreDynamics: true,
          ),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'c2',
      title: 'Percussive hits',
      description: 'Taks: tap the shell between notes for a groove.',
      lessons: [
        lesson('c2.l1', 'First taks', [
          rhythm(
            'T T T T',
            bpm: 60,
            repeat: 2,
            instruction: 'Tap the shell next to a note with your fingertips',
          ),
          rhythm('0 T 0 T', bpm: 60, repeat: 2),
          rhythm('4 T 5 T', bpm: 65, repeat: 2),
        ]),
        lesson('c2.l2', 'Taks on eighths', [
          rhythm('0 T:1/2 T:1/2 0 T:1/2 T:1/2', bpm: 60, repeat: 2),
          rhythm('0 T:1/2 T:1/2 4 T:1/2 T:1/2', bpm: 65, repeat: 2),
          rhythm('T:1/2 T:1/2 0 T:1/2 T:1/2 6', bpm: 65, repeat: 2),
        ]),
        lesson('c2.l3', 'Notes and taks', [
          rhythm('0 T 4 T 5 T 6 T', bpm: 70),
          rhythm('0 4:1/2 T:1/2 5 6:1/2 T:1/2', bpm: 65, repeat: 2),
          rhythm('0 T:1/2 4:1/2 T 6:1/2 5:1/2', bpm: 65, repeat: 2),
        ]),
        lesson('c2.l4', 'First grooves', [
          rhythm('0 T:1/2 T:1/2 4 T 0 T:1/2 T:1/2 6 T', bpm: 70),
          rhythm('0 T:1/2 6:1/2 T 5:1/2 4:1/2', bpm: 70, repeat: 2),
          rhythm('0:1/2 T:1/2 T:1/2 0:1/2 T:1/2 T:1/2 8 ', bpm: 70, repeat: 2),
        ]),
        lesson('c2.cp', 'Checkpoint', [
          rhythm('0 T 4 T 5 T 6 T', bpm: 75),
          rhythm('0 T:1/2 T:1/2 4 T 0 T:1/2 T:1/2 6 T', bpm: 75),
          rhythm('0 T:1/2 6:1/2 T 5:1/2 4:1/2', bpm: 75, repeat: 2),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'c3',
      title: 'Ghost notes',
      description: 'Quiet filler notes between the main hits.',
      lessons: [
        lesson('c3.l1', 'Whisper notes', [
          rhythm(
            '0 4? 0 4?',
            bpm: 60,
            repeat: 2,
            scoreDynamics: true,
            instruction: 'Ghost notes are barely touched, much softer',
          ),
          rhythm('4 5? 4 5?', bpm: 60, repeat: 2, scoreDynamics: true),
          rhythm('0 0? 0? 0', bpm: 60, repeat: 2, scoreDynamics: true),
        ]),
        lesson('c3.l2', 'Ghosts on eighths', [
          rhythm(
            '0 4?:1/2 4?:1/2 0 5?:1/2 5?:1/2',
            bpm: 60,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '4:1/2 5?:1/2 6:1/2 5?:1/2 4:1/2 5?:1/2 6:1/2 5?:1/2',
            bpm: 60,
            repeat: 2,
            scoreDynamics: true,
          ),
        ]),
        lesson('c3.l3', 'Accents and ghosts', [
          rhythm(
            '0! 4?:1/2 5?:1/2 0 6?:1/2 5?:1/2',
            bpm: 60,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm('0! 4? 5 6? 0! 6? 5 4?', bpm: 65, scoreDynamics: true),
          rhythm(
            '0!:1/2 4?:1/2 4?:1/2 0:1/2 6?:1/2 6?:1/2 8!:1/2 6?:1/2',
            bpm: 65,
            repeat: 2,
            scoreDynamics: true,
          ),
        ]),
        lesson('c3.l4', 'Ghosts and taks', [
          rhythm(
            '0 4?:1/2 T:1/2 0 5?:1/2 T:1/2',
            bpm: 65,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0! T:1/2 4?:1/2 6 T:1/2 5?:1/2',
            bpm: 65,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0! 4?:1/2 5?:1/2 T 6?:1/2 5?:1/2 0! 8?:1/2 6?:1/2 T 5?:1/2 4?:1/2',
            bpm: 70,
            scoreDynamics: true,
          ),
        ]),
        lesson('c3.cp', 'Checkpoint', [
          rhythm(
            '4:1/2 5?:1/2 6:1/2 5?:1/2 4:1/2 5?:1/2 6:1/2 5?:1/2',
            bpm: 70,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm('0! 4? 5 6? 0! 6? 5 4?', bpm: 70, scoreDynamics: true),
          rhythm(
            '0! 4?:1/2 5?:1/2 T 6?:1/2 5?:1/2 0! 8?:1/2 6?:1/2 T 5?:1/2 4?:1/2',
            bpm: 75,
            scoreDynamics: true,
          ),
        ], checkpoint: true),
      ],
    ),
    // "What Shall We Do with the Drunken Sailor" (traditional sea shanty),
    // in D with the tonic on D4 (4). Original (D Dorian):
    //   A A A A A A A D F A    (What shall we do with the drunken sailor)
    //   G G G G G G G C E G
    //   A A A A A A A B C D'   (adapted: the top D5 does not exist, so this
    //                           line turns around on C5: A G A C5)
    //   C' A G E D             (Early in the morning)
    // Chorus "Way hay and up she rises" uses the same melody with long
    // accented notes. Taks fill the gaps between phrases.
    // A=8 G=7 F=6 E=5 D=4 C=3 C5=9.
    songSection(
      const Song(
        id: 'c.song',
        title: 'Drunken Sailor',
        description: 'A sea shanty with accents and taks between phrases.',
        bpm: 92,
        scoreDynamics: true,
        phrases: [
          '8! 8:1/2 8:1/2 8 8:1/2 8:1/2 8! 4 6 8',
          '7! 7:1/2 7:1/2 7 7:1/2 7:1/2 7! 3 5 7',
          '8! 8:1/2 8:1/2 8 8:1/2 8:1/2 8! 7 8 9',
          '9!:3/2 8:1/2 7 5 4!:2 T T',
          '8!:2 8!:2 8 8:1/2 8:1/2 4 6',
          '7!:2 7!:2 7 7:1/2 7:1/2 3 5',
          '8!:2 8!:2 8 8:1/2 8:1/2 8 9',
          '9!:3/2 8:1/2 7 5 4!:2 T:1/2 T:1/2 0!',
        ],
      ),
    ),
  ],
);
