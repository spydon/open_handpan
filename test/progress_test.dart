import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/curriculum/dsl.dart';
import 'package:open_handpan/curriculum/models.dart';
import 'package:open_handpan/progress/mistake_stats.dart';
import 'package:open_handpan/progress/streak.dart';
import 'package:open_handpan/progress/unlock_rules.dart';

void main() {
  group('StreakState', () {
    const d1 = Day(2026, 12, 30);
    const d2 = Day(2026, 12, 31);
    const d3 = Day(2027, 1, 1);
    const d5 = Day(2027, 1, 3);

    test('consecutive days grow the streak, across a year boundary', () {
      final s = const StreakState()
          .recordPractice(d1)
          .recordPractice(d2)
          .recordPractice(d3);
      expect(s.current, 3);
      expect(s.longest, 3);
    });

    test('practising twice on a day counts once', () {
      final s = const StreakState().recordPractice(d1).recordPractice(d1);
      expect(s.current, 1);
    });

    test('a missed day resets the streak', () {
      final s = const StreakState()
          .recordPractice(d1)
          .recordPractice(d2)
          .recordPractice(d5);
      expect(s.current, 1);
      expect(s.longest, 2);
    });

    test('shown streak is kept until the end of the next day', () {
      final s = const StreakState().recordPractice(d1).recordPractice(d2);
      expect(s.currentOn(d2), 2);
      expect(s.currentOn(d3), 2);
      expect(s.currentOn(d5), 0);
    });

    test('round trips through JSON', () {
      final s = const StreakState().recordPractice(d1);
      final copy = StreakState.fromJson(s.toJson());
      expect(copy.lastDay, d1);
      expect(copy.current, 1);
    });
  });

  group('UnlockRules', () {
    Section section(String id) => Section(
      id: id,
      title: id,
      description: '',
      lessons: [
        lesson('$id.1', '1', [const FindNote(0)]),
        lesson('$id.2', '2', [const FindNote(0)]),
        lesson('$id.cp', 'cp', [const FindNote(0)], checkpoint: true),
      ],
    );
    final curriculum = Curriculum(
      scaleId: 'x',
      units: [
        Unit(
          id: 'u',
          title: 'u',
          sections: [section('a'), section('b'), section('c'), section('d')],
        ),
      ],
    );
    Lesson l(String id) => curriculum.lessonById(id)!;

    test('first lesson is unlocked, the rest locked', () {
      final rules = UnlockRules(curriculum, {});
      expect(rules.status(l('a.1')), LessonStatus.unlocked);
      expect(rules.status(l('a.2')), LessonStatus.locked);
      expect(rules.status(l('b.1')), LessonStatus.locked);
      expect(rules.nextLesson, l('a.1'));
    });

    test('one star unlocks the next lesson', () {
      final rules = UnlockRules(curriculum, {'a.1': 1});
      expect(rules.status(l('a.1')), LessonStatus.completed);
      expect(rules.status(l('a.2')), LessonStatus.unlocked);
      expect(rules.nextLesson, l('a.2'));
    });

    test('the next section checkpoint can be used to test out', () {
      final rules = UnlockRules(curriculum, {});
      expect(rules.testOutSection?.id, 'b');
      expect(rules.canPlay(l('b.cp')), isTrue);
      expect(rules.canPlay(l('b.1')), isFalse);
    });

    test('passing a checkpoint unlocks the whole section and the next', () {
      final rules = UnlockRules(curriculum, {'a.cp': 2});
      expect(rules.isSectionComplete(curriculum.sections.first), isTrue);
      expect(rules.status(l('a.2')), LessonStatus.unlocked);
      expect(rules.status(l('b.1')), LessonStatus.unlocked);
      expect(rules.nextLesson, l('b.1'));
    });

    test('testing out opens that section and the next test-out', () {
      final rules = UnlockRules(curriculum, {'b.cp': 1});
      expect(rules.status(l('b.1')), LessonStatus.unlocked);
      expect(rules.status(l('c.1')), LessonStatus.unlocked);
      expect(rules.testOutSection?.id, 'd');
      expect(rules.canPlay(l('d.cp')), isTrue);
    });
  });

  test('MistakeStats ranks the weakest notes and transitions', () {
    var stats = const MistakeStats();
    for (var i = 0; i < 5; i++) {
      stats = stats
          .recordNote(1, missed: false)
          .recordNote(2, missed: true, previous: 1)
          .recordNote(3, missed: false, previous: 2);
    }
    expect(stats.weakestNotes().first, 2);
    expect(stats.weakestTransitions().first, (1, 2));
    final copy = MistakeStats.fromJson(stats.toJson());
    expect(copy.notes[2]!.misses, 5);
  });
}
