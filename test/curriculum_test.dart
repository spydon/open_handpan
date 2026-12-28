import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/curriculum/content/d_kurd_10/curriculum.dart';
import 'package:open_handpan/curriculum/dsl.dart';
import 'package:open_handpan/curriculum/models.dart';
import 'package:open_handpan/curriculum/song.dart';
import 'package:open_handpan/instrument/scales/d_kurd.dart';

bool _validNote(int n) => n == tak || (n >= 0 && n < dKurd10.length);

List<int> _notesOf(Exercise e) => switch (e) {
  FindNote(:final note) => [note],
  PlaySequence(:final notes) => notes,
  Rhythm(:final hits) => [for (final h in hits) h.note],
  EarTraining(:final notes) => notes,
  Improvisation(:final allowedNotes, :final startOn, :final endOn) => [
    ...allowedNotes,
    ?startOn,
    ?endOn,
  ],
};

void main() {
  final curriculum = dKurd10Curriculum;

  group('D Kurd 10 curriculum', () {
    test('has five units with the expected sections', () {
      expect(curriculum.units.map((u) => u.id), ['a', 'b', 'c', 'd', 'e']);
      expect(curriculum.sections.map((s) => s.id), [
        'a1', 'a2', 'a3', 'a4', 'a.song', //
        'b1', 'b2', 'b3', 'b4', 'b.song',
        'c1', 'c2', 'c3', 'c.song',
        'd1', 'd2', 'd3', 'd4', 'd.song',
        'e1', 'e2', 'e3', 'e.song',
      ]);
    });

    test('lesson ids are unique', () {
      final ids = curriculum.lessons.map((l) => l.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('section ids are unique', () {
      final ids = curriculum.sections.map((s) => s.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('every section ends with its only checkpoint', () {
      for (final section in curriculum.sections) {
        expect(section.lessons.last.isCheckpoint, isTrue, reason: section.id);
        expect(
          section.lessons.where((l) => l.isCheckpoint).length,
          1,
          reason: section.id,
        );
      }
    });

    test('every unit ends with a song section', () {
      for (final unit in curriculum.units) {
        expect(unit.sections.last.isSong, isTrue, reason: unit.id);
        expect(unit.sections.where((s) => s.isSong).length, 1, reason: unit.id);
      }
    });

    test('every lesson has exercises and prompts', () {
      for (final lesson in curriculum.lessons) {
        expect(lesson.exercises, isNotEmpty, reason: lesson.id);
        expect(lesson.promptCount, greaterThan(0), reason: lesson.id);
      }
    });

    test('all notes exist on the instrument', () {
      for (final lesson in curriculum.lessons) {
        for (final exercise in lesson.exercises) {
          for (final note in _notesOf(exercise)) {
            expect(_validNote(note), isTrue, reason: '${lesson.id}: $note');
          }
        }
      }
    });

    test('rhythm exercises are sorted, playable and in tempo range', () {
      for (final lesson in curriculum.lessons) {
        for (final e in lesson.exercises.whereType<Rhythm>()) {
          expect(e.hits, isNotEmpty, reason: lesson.id);
          for (var i = 1; i < e.hits.length; i++) {
            expect(
              e.hits[i].beat,
              greaterThan(e.hits[i - 1].beat),
              reason: lesson.id,
            );
          }
          expect(e.bpm, inInclusiveRange(40, 130), reason: lesson.id);
          // Hits must be far enough apart for the onset detector (70 ms).
          for (var i = 1; i < e.hits.length; i++) {
            final gapMs = (e.hits[i].beat - e.hits[i - 1].beat) * e.msPerBeat;
            expect(gapMs, greaterThanOrEqualTo(100), reason: lesson.id);
          }
        }
      }
    });

    test('rhythm basics starts with a metronome, then only counts in', () {
      final section = curriculum.sections.firstWhere((s) => s.id == 'a4');
      expect(section.lessons.map((l) => l.metronome), [
        for (var i = 0; i < 10; i++) i < 5,
      ]);
      final withMetronome = curriculum.lessons.where((l) => l.metronome);
      expect(withMetronome.length, 5);
    });

    test('improvisations have valid rules', () {
      for (final lesson in curriculum.lessons) {
        for (final e in lesson.exercises.whereType<Improvisation>()) {
          expect(e.allowedNotes, isNotEmpty, reason: lesson.id);
          expect(e.noteCount, greaterThan(0), reason: lesson.id);
          if (e.startOn != null) {
            expect(e.allowedNotes, contains(e.startOn), reason: lesson.id);
          }
          if (e.endOn != null) {
            expect(e.allowedNotes, contains(e.endOn), reason: lesson.id);
          }
        }
      }
    });

    test('endurance lessons last between one and three minutes', () {
      final section = curriculum.sections.firstWhere((s) => s.id == 'e3');
      for (final lesson in section.lessons) {
        final rhythm = lesson.exercises.whereType<Rhythm>().first;
        final seconds = rhythm.lengthInBeats * rhythm.msPerBeat / 1000;
        expect(seconds, inInclusiveRange(55, 180), reason: lesson.id);
      }
    });
  });

  group('dsl', () {
    test('parsePattern reads notes, taks, rests, dynamics and hands', () {
      final p = parsePattern('0!R 3?L:1/2 T:2 -:1/3 9');
      expect(p.map((n) => n.note), [0, 3, tak, null, 9]);
      expect(p.map((n) => n.beats), [1, 0.5, 2, closeTo(1 / 3, 1e-9), 1]);
      expect(p[0].dynamic, Dynamic.accent);
      expect(p[0].hand, Hand.right);
      expect(p[1].dynamic, Dynamic.ghost);
      expect(p[1].hand, Hand.left);
      expect(p[4].dynamic, isNull);
    });

    test('parsePattern rejects bad tokens', () {
      expect(() => parsePattern('0 x 1'), throwsFormatException);
    });

    test('hits skip rests and accumulate beats', () {
      final h = hits('0 -:1/2 4:1/2 T', startBeat: 4);
      expect(h.map((x) => x.beat), [4, 5.5, 6]);
      expect(h.map((x) => x.note), [0, 4, tak]);
      expect(patternBeats('0 -:1/2 4:1/2 T'), 3);
    });

    test('rhythm repeats the pattern', () {
      final r = rhythm('0 4', bpm: 60, repeat: 3);
      expect(r.hits.map((h) => h.beat), [0, 1, 2, 3, 4, 5]);
    });
  });

  group('songSection', () {
    const song = Song(
      id: 'test.song',
      title: 'Test',
      bpm: 80,
      phrases: ['4 5 6:2', '6 5 4:2', '0 4 6:2', '6 4 0:2'],
    );
    final section = songSection(song);

    test('builds meet, phrase, joining, halves, slow and performance', () {
      expect(section.isSong, isTrue);
      expect(section.lessons.map((l) => l.id), [
        'test.song.meet',
        'test.song.p1',
        'test.song.p2',
        'test.song.p3',
        'test.song.p4',
        'test.song.j1',
        'test.song.j3',
        'test.song.halves',
        'test.song.slow',
        'test.song.perform',
      ]);
    });

    test('ends with a full-tempo performance checkpoint', () {
      final perform = section.lessons.last;
      expect(perform.isCheckpoint, isTrue);
      final rhythm = perform.exercises.single as Rhythm;
      expect(rhythm.bpm, song.bpm);
      expect(rhythm.hits.length, notes(song.fullPattern).length);
    });

    test('by-ear songs teach phrases with ear training', () {
      final byEar = songSection(
        const Song(
          id: 'ear',
          title: 'Ear',
          bpm: 80,
          byEar: true,
          phrases: ['4 5'],
        ),
      );
      final phrase = byEar.lessons.firstWhere((l) => l.id == 'ear.p1');
      expect(phrase.exercises.first, isA<EarTraining>());
    });
  });
}
