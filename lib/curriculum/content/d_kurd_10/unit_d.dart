import '../../dsl.dart';
import '../../models.dart';
import '../../song.dart';

// D Kurd 10 indices: 0 D3 (ding) | 1 A3, 2 B♭3, 3 C4, 4 D4, 5 E4, 6 F4,
// 7 G4, 8 A4, 9 C5.

const _all = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

final unitD = Unit(
  id: 'd',
  title: 'Time, ear & reading',
  sections: [
    Section(
      id: 'd1',
      title: 'Triplets & syncopation',
      description: 'Three in a beat, off-beat accents and swing.',
      lessons: [
        lesson('d1.l1', 'Triplets', [
          rhythm(
            '0 4:1/3 5:1/3 6:1/3 0 6:1/3 5:1/3 4:1/3',
            bpm: 55,
            repeat: 2,
            instruction: 'Three even notes in one beat',
          ),
          rhythm('4:1/3 5:1/3 6:1/3 8 4:1/3 5:1/3 6:1/3 8', bpm: 60),
          rhythm('0:1/3 4:1/3 6:1/3 8:1/3 6:1/3 4:1/3 0 -', bpm: 60, repeat: 2),
        ]),
        lesson('d1.l2', 'Off-beats', [
          rhythm(
            '0 -:1/2 4:1/2 0 -:1/2 5:1/2',
            bpm: 60,
            repeat: 2,
            instruction: 'Play the notes between the beats',
          ),
          rhythm('-:1/2 4:1/2 -:1/2 5:1/2 -:1/2 6:1/2 0', bpm: 65, repeat: 2),
          rhythm('0:1/2 4 5 6:1/2 0', bpm: 65, repeat: 2),
        ]),
        lesson('d1.l3', 'Syncopated accents', [
          rhythm(
            '0!:1/2 4:1/2 4:1/2 5!:1/2 5:1/2 6:1/2 6!:1/2 5:1/2',
            bpm: 65,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0 4!:1/2 5:1/2 -:1/2 6!:1/2 5:1/2 4:1/2',
            bpm: 70,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm(
            '0:1/2 8!:1/2 -:1/2 7:1/2 6! 0',
            bpm: 70,
            repeat: 2,
            scoreDynamics: true,
          ),
        ]),
        lesson('d1.l4', 'Swing', [
          rhythm(
            '4:2/3 5:1/3 6:2/3 5:1/3 4:2/3 5:1/3 6',
            bpm: 70,
            repeat: 2,
            instruction: 'Long-short, long-short: a lazy swing',
          ),
          rhythm('0:2/3 4:1/3 0:2/3 6:1/3 0:2/3 8:1/3 6 ', bpm: 75, repeat: 2),
          rhythm('0 T:2/3 4:1/3 0 T:2/3 6:1/3', bpm: 80, repeat: 2),
        ]),
        lesson('d1.cp', 'Checkpoint', [
          rhythm('0:1/3 4:1/3 6:1/3 8:1/3 6:1/3 4:1/3 0 -', bpm: 65, repeat: 2),
          rhythm('-:1/2 4:1/2 -:1/2 5:1/2 -:1/2 6:1/2 0', bpm: 70, repeat: 2),
          rhythm(
            '0 4!:1/2 5:1/2 -:1/2 6!:1/2 5:1/2 4:1/2',
            bpm: 75,
            repeat: 2,
            scoreDynamics: true,
          ),
          rhythm('0:2/3 4:1/3 0:2/3 6:1/3 0:2/3 8:1/3 6', bpm: 80, repeat: 2),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'd2',
      title: 'Time signatures',
      description: 'Waltzes in 3/4 and 6/8, then odd meters: 5/4 and 7/8.',
      lessons: [
        lesson('d2.l1', 'Three-four', [
          rhythm(
            '0! 4 5',
            bpm: 80,
            beatsPerBar: 3,
            repeat: 4,
            instruction: 'A waltz: ONE two three',
          ),
          rhythm('0! 6 8 0! 6 5', bpm: 85, beatsPerBar: 3, repeat: 2),
          rhythm('0!:2 4 0!:2 6', bpm: 85, beatsPerBar: 3, repeat: 2),
        ]),
        lesson('d2.l2', 'Six-eight', [
          rhythm(
            '0! 4 5 0! 6 5',
            bpm: 100,
            beatsPerBar: 6,
            beatUnit: 8,
            repeat: 2,
            instruction: 'Two groups of three: ONE two three FOUR five six',
          ),
          rhythm(
            '0!:2 4 6:2 5',
            bpm: 105,
            beatsPerBar: 6,
            beatUnit: 8,
            repeat: 2,
          ),
          rhythm(
            '0! T 4 6! T 5',
            bpm: 110,
            beatsPerBar: 6,
            beatUnit: 8,
            repeat: 2,
          ),
        ]),
        lesson('d2.l3', 'Five-four', [
          rhythm(
            '0! 4 5 0! 6',
            bpm: 75,
            beatsPerBar: 5,
            repeat: 2,
            instruction: 'Five beats: 3 + 2',
          ),
          rhythm('0! 4 6 8! 6', bpm: 80, beatsPerBar: 5, repeat: 2),
          rhythm('0! T 4 0! T', bpm: 85, beatsPerBar: 5, repeat: 2),
        ]),
        lesson('d2.l4', 'Seven-eight', [
          rhythm(
            '0! 4 0! 5 0! 6 5',
            bpm: 100,
            beatsPerBar: 7,
            beatUnit: 8,
            repeat: 2,
            instruction: 'Seven eighths: 2 + 2 + 3',
          ),
          rhythm(
            '0! T 4! T 6! T T',
            bpm: 105,
            beatsPerBar: 7,
            beatUnit: 8,
            repeat: 2,
          ),
          rhythm(
            '0! 4 5! 6 5! 8 6',
            bpm: 110,
            beatsPerBar: 7,
            beatUnit: 8,
            repeat: 2,
          ),
        ]),
        lesson('d2.cp', 'Checkpoint', [
          rhythm('0! 6 8 0! 6 5', bpm: 90, beatsPerBar: 3, repeat: 2),
          rhythm(
            '0! T 4 6! T 5',
            bpm: 110,
            beatsPerBar: 6,
            beatUnit: 8,
            repeat: 2,
          ),
          rhythm('0! 4 6 8! 6', bpm: 85, beatsPerBar: 5, repeat: 2),
          rhythm(
            '0! 4 5! 6 5! 8 6',
            bpm: 110,
            beatsPerBar: 7,
            beatUnit: 8,
            repeat: 2,
          ),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'd3',
      title: 'Ear training',
      description: 'Listen to the phone and play back what you hear.',
      lessons: [
        lesson('d3.l1', 'Single notes', [
          const EarTraining([0], instruction: 'Listen: this is the ding'),
          const EarTraining([4]),
          const EarTraining([8]),
          ...earPhrases([0, 4, 8], count: 5, length: 1, seed: 301),
        ]),
        lesson('d3.l2', 'More single notes', [
          ...earPhrases([0, 1, 3, 4, 6], count: 5, length: 1, seed: 302),
          ...earPhrases(_all, count: 5, length: 1, seed: 303),
        ]),
        lesson('d3.l3', 'Intervals', [
          const EarTraining([
            4,
            6,
          ], instruction: 'Two notes, one after another'),
          const EarTraining([4, 8]),
          const EarTraining([0, 4]),
          ...earPhrases([0, 4, 5, 6, 8], count: 5, length: 2, seed: 304),
        ]),
        lesson('d3.l4', 'Short phrases', [
          const EarTraining([4, 5, 6]),
          const EarTraining([6, 5, 4]),
          ...earPhrases([0, 4, 5, 6, 7, 8], count: 4, length: 3, seed: 305),
          ...earPhrases(_all, count: 3, length: 4, seed: 306),
        ]),
        lesson('d3.cp', 'Checkpoint', [
          ...earPhrases(_all, count: 3, length: 1, seed: 307),
          ...earPhrases(_all, count: 3, length: 2, seed: 308),
          ...earPhrases(_all, count: 3, length: 3, seed: 309),
          ...earPhrases(_all, count: 2, length: 4, seed: 310),
        ], checkpoint: true),
      ],
    ),
    Section(
      id: 'd4',
      title: 'Sight-reading',
      description: 'Play from the staff alone, without highlights.',
      lessons: [
        lesson('d4.l1', 'Reading single notes', [
          ...findNotes(
            [0, 4, 6, 8],
            count: 6,
            seed: 401,
            notation: Notation.staff,
          ),
          ...findNotes(_all, count: 6, seed: 402, notation: Notation.staff),
        ]),
        lesson('d4.l2', 'Reading steps', [
          seq('4 5 6', notation: Notation.staff),
          seq('6 5 4', notation: Notation.staff),
          seq('1 2 3 4', notation: Notation.staff),
          seq('5 6 7 8 9', notation: Notation.staff),
          seq('9 8 7 6 5 4', notation: Notation.staff),
        ]),
        lesson('d4.l3', 'Reading leaps', [
          seq('0 4 6 8', notation: Notation.staff),
          seq('1 3 5 7 9', notation: Notation.staff),
          seq('0 8 6 4', notation: Notation.staff),
          seq('1 8 3 9', notation: Notation.staff),
          seq('0 4 6 5 4 3 1', notation: Notation.staff),
        ]),
        lesson('d4.l4', 'Reading in time', [
          rhythm('0 4 5 6', bpm: 60, repeat: 2, notation: Notation.staff),
          rhythm(
            '0 6 5 4:1/2 3:1/2',
            bpm: 65,
            repeat: 2,
            notation: Notation.staff,
          ),
          rhythm(
            '0 4:1/2 6:1/2 8 6 5:1/2 4:1/2 3 1 0',
            bpm: 70,
            notation: Notation.staff,
          ),
        ]),
        lesson('d4.cp', 'Checkpoint', [
          ...findNotes(_all, count: 4, seed: 403, notation: Notation.staff),
          seq('1 3 5 7 9 8 6 4', notation: Notation.staff),
          seq('0 4 6 5 4 3 1', notation: Notation.staff),
          rhythm(
            '0 4:1/2 6:1/2 8 6 5:1/2 4:1/2 3 1 0',
            bpm: 75,
            notation: Notation.staff,
          ),
        ], checkpoint: true),
      ],
    ),
    // "Amazing Grace" (tune "New Britain", 1829), in F major and 3/4.
    // Every note of the melody fits: C4=3 D4=4 F4=6 G4=7 A4=8 C5=9.
    // Original (in F):
    //   C | F2 A/F/ | A2 G | F2 D | C2 C | F2 A/F/ | A2 G | C'3 |
    //   C'2 A | C'2 A/F/ | A2 G | F2 D | C2 C | F2 A/F/ | A2 G | F3 ||
    // Phrases are taught by ear, and the final runs are read from the staff.
    songSection(
      const Song(
        id: 'd.song',
        title: 'Amazing Grace',
        description: 'A slow waltz, learned by ear and played from the staff.',
        bpm: 84,
        beatsPerBar: 3,
        byEar: true,
        fromStaff: true,
        phrases: [
          // Starts with a pickup on beat three.
          '-:2 3 6:2 8:1/2 6:1/2 8:2 7',
          '6:2 4 3:2 3',
          '6:2 8:1/2 6:1/2 8:2 7 9:3',
          '9:2 8 9:2 8:1/2 6:1/2 8:2 7',
          '6:2 4 3:2 3',
          '6:2 8:1/2 6:1/2 8:2 7 6:3',
        ],
      ),
    ),
  ],
);
