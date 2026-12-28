import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/note_classifier.dart';
import 'package:open_handpan/audio/note_input.dart';
import 'package:open_handpan/audio/sound_service.dart';
import 'package:open_handpan/curriculum/models.dart';
import 'package:open_handpan/features/lesson/lesson_session.dart';

/// A classification of ten notes (and the tak score last) where [note] won
/// with [confidence] and the other notes scored as given in [others].
Classification heard(
  int note,
  double confidence, {
  Map<int, double> others = const {},
  double takScore = 0.5,
}) {
  final scores = [for (var i = 0; i < 10; i++) others[i] ?? 0.1, takScore];
  if (note >= 0) scores[note] = confidence;
  if (note == tak) scores.last = confidence;
  return Classification(note: note, confidence: confidence, scores: scores);
}

NoteEvent event(Classification c, int timeUs, {bool faint = false}) =>
    NoteEvent(
      note: c.note!,
      timeUs: timeUs,
      loudnessDb: -12,
      classification: c,
      faint: faint,
    );

class _Effects implements SessionEffects {
  final missed = <(int, bool)>[];

  @override
  Future<void> playSequence(List<int> notes) async {}
  @override
  ClickTrack playClicks({
    required int firstAtUs,
    required double intervalUs,
    required List<bool> accents,
  }) => throw UnsupportedError('No clicks');
  @override
  bool get clickSound => false;
  @override
  int get inputLatencyMs => 0;
  @override
  void recordNote(int note, {required bool missed, int? previous}) =>
      this.missed.add((note, missed));
}

void main() {
  group('judgeClassification', () {
    test('the expected note is correct, however weak', () {
      expect(judgeClassification(heard(3, 0.5), 3), Judgement.correct);
    });

    test('a clear, different note is wrong', () {
      final c = heard(4, 0.95, others: {3: 0.4});
      expect(judgeClassification(c, 3), Judgement.wrong);
    });

    test('a weak match for a different note is unsure', () {
      final c = heard(4, 0.65, others: {3: 0.2});
      expect(judgeClassification(c, 3), Judgement.unsure);
    });

    test('a strong match that also resembles the target is unsure', () {
      final c = heard(4, 0.9, others: {3: 0.8});
      expect(judgeClassification(c, 3), Judgement.unsure);
    });

    test('a faint sound is never a mistake, but can be right', () {
      final wrong = event(heard(0, 0.95), 0, faint: true);
      expect(wrong.judge(7), Judgement.unsure);
      final right = event(heard(7, 0.95), 0, faint: true);
      expect(right.judge(7), Judgement.correct);
    });

    test('a clear note when a tak was expected is wrong', () {
      expect(judgeClassification(heard(4, 0.9), tak), Judgement.wrong);
    });

    test('a tak is only wrong if it sounds nothing like the target', () {
      expect(
        judgeClassification(heard(tak, 0.9, others: {3: 0.1}), 3),
        Judgement.wrong,
      );
      expect(
        judgeClassification(heard(tak, 0.9, others: {3: 0.6}), 3),
        Judgement.unsure,
      );
    });
  });

  group('lesson', () {
    late StreamController<NoteEvent> events;
    late _Effects effects;
    late LessonSession session;
    var time = 0;

    setUp(() {
      events = StreamController<NoteEvent>();
      effects = _Effects();
      session = LessonSession(
        lesson: const Lesson(
          id: 'test',
          title: 'Test',
          exercises: [
            PlaySequence([1, 2]),
          ],
        ),
        events: events.stream,
        effects: effects,
      );
    });

    tearDown(() {
      session.dispose();
      events.close();
    });

    Future<void> play(Classification c) async {
      time += 1000000;
      events.add(event(c, time));
      await pumpEventQueue();
    }

    test('an unsure note is shown but costs nothing', () async {
      await play(heard(5, 0.7));
      expect(session.unsureNote, 5);
      expect(session.wrongNote, isNull);
      expect(session.position, 0);

      await play(heard(1, 0.9));
      await play(heard(2, 0.9));
      expect(session.unsureNote, isNull);
      expect(session.phase, ExercisePhase.done);
      expect(session.exerciseCorrect, 2);
      expect(effects.missed, [(1, false), (2, false)]);
    });

    test('a sure wrong note is a mistake', () async {
      await play(heard(5, 0.95));
      expect(session.wrongNote, 5);
      expect(session.unsureNote, isNull);

      await play(heard(1, 0.9));
      await play(heard(2, 0.9));
      expect(session.exerciseCorrect, 1);
      expect(effects.missed, [(1, true), (2, false)]);
    });
  });
}
