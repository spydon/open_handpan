import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/curriculum/content/d_kurd_10/curriculum.dart';
import 'package:open_handpan/curriculum/curriculum_provider.dart';
import 'package:open_handpan/curriculum/models.dart';
import 'package:open_handpan/instrument/instrument_setup.dart';
import 'package:open_handpan/instrument/scales/d_kurd.dart';
import 'package:open_handpan/progress/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Positive = the player's left side, negative = right side.
double _side(double angle) => (angle - 180 + 540) % 360 - 180;

void main() {
  group('layout', () {
    test('9 and 10 note D Kurds', () {
      expect(dKurd9.notes.map((n) => n.name), [
        'D3', 'A3', 'B♭3', 'C4', 'D4', 'E4', 'F4', 'G4', 'A4', //
      ]);
      expect(dKurd10.length, 10);
      expect(dKurd10.notes.last.name, 'C5');
    });

    test('single note towards you: A3 at 6 o\'clock, B♭3 left', () {
      final scale = dKurd(10);
      expect(scale[1].angle, 180);
      expect(_side(scale[2].angle), greaterThan(0));
      expect(_side(scale[3].angle), lessThan(0));
    });

    test('two notes towards you: A3 and B♭3 straddle 6 o\'clock', () {
      for (final count in supportedNoteCounts) {
        final scale = dKurd(
          count,
          orientation: HandpanOrientation.pairTowardsYou,
        );
        final step = 360 / (count - 1);
        expect(_side(scale[1].angle), closeTo(-step / 2, 1e-9));
        expect(_side(scale[2].angle), closeTo(step / 2, 1e-9));
        // B♭3 stays on the left and C4 on the right like the other layout.
        expect(_side(scale[3].angle), lessThan(0));
        expect(_side(scale[4].angle), greaterThan(0));
        // Every field gets its own place.
        final angles = scale.notes.skip(1).map((n) => n.angle).toSet();
        expect(angles.length, count - 1);
      }
    });
  });

  group('D Kurd 9 curriculum', () {
    test('has the same lessons, using only notes that exist', () {
      expect(
        dKurd9Curriculum.lessons.map((l) => l.id),
        dKurd10Curriculum.lessons.map((l) => l.id),
      );
      for (final lesson in dKurd9Curriculum.lessons) {
        expect(lesson.exercises, isNotEmpty, reason: lesson.id);
        for (final e in lesson.exercises) {
          for (final n in _notesOf(e)) {
            expect(n == tak || (n >= 0 && n < 9), isTrue, reason: lesson.id);
          }
          expect(e.promptCount, greaterThan(0), reason: lesson.id);
        }
      }
    });

    test('runs drop C5, songs and rhythms use the closest note (A4)', () {
      final run = dKurd9Curriculum.lessons
          .expand((l) => l.exercises)
          .whereType<PlaySequence>()
          .firstWhere((e) => e.notes.length == 9 && e.notes.first == 0);
      expect(run.notes, [0, 1, 2, 3, 4, 5, 6, 7, 8]);

      // "1 9 1 9" jumps stay jumps.
      final jumps = dKurd9Curriculum.lessons
          .expand((l) => l.exercises)
          .whereType<Rhythm>()
          .where((r) => r.hits.length >= 4)
          .map((r) => r.hits.take(4).map((h) => h.note).join(' '));
      expect(jumps, contains('1 8 1 8'));

      final songs = dKurd9Curriculum.sections.where((s) => s.isSong).toList();
      final songs10 = dKurd10Curriculum.sections.where((s) => s.isSong);
      for (final (i, song10) in songs10.indexed) {
        final song = songs[i];
        final perf = song.checkpoint.exercises.single;
        final perf10 = song10.checkpoint.exercises.single;
        expect(perf.promptCount, perf10.promptCount, reason: song.id);
      }
    });
  });

  test('9 note improvisation rules can all be met', () {
    for (final lesson in dKurd9Curriculum.lessons) {
      for (final e in lesson.exercises.whereType<Improvisation>()) {
        if (e.startOn != null) {
          expect(e.allowedNotes, contains(e.startOn), reason: lesson.id);
        }
        if (e.endOn != null) {
          expect(e.allowedNotes, contains(e.endOn), reason: lesson.id);
        }
      }
    }
  });

  test('the setup picks the scale, curriculum and storage keys', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    expect(container.read(currentScaleProvider).id, 'd_kurd_10');

    await container
        .read(instrumentSetupProvider.notifier)
        .set(
          const InstrumentSetup(
            noteCount: 9,
            orientation: HandpanOrientation.pairTowardsYou,
          ),
        );
    expect(container.read(currentScaleProvider).length, 9);
    expect(container.read(curriculumProvider).scaleId, 'd_kurd_9');
    expect(container.read(selectedScaleIdProvider), 'd_kurd_9');
    expect(
      InstrumentSetup.fromJson(
        InstrumentSetup(
          noteCount: 9,
          orientation: HandpanOrientation.pairTowardsYou,
        ).toJson(),
      ).orientation,
      HandpanOrientation.pairTowardsYou,
    );
  });
}
