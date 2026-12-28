import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/clock.dart';
import 'package:open_handpan/audio/dsp.dart';
import 'package:open_handpan/audio/note_classifier.dart';
import 'package:open_handpan/audio/note_input.dart';
import 'package:open_handpan/audio/sound_service.dart';
import 'package:open_handpan/curriculum/adapt.dart';
import 'package:open_handpan/curriculum/content/d_kurd_10/curriculum.dart';
import 'package:open_handpan/curriculum/dsl.dart';
import 'package:open_handpan/features/lesson/lesson_session.dart';
import 'package:open_handpan/instrument/scales/d_kurd.dart';

import 'audio_detection_test.dart' show detect, render, sr;
import 'note_input_test.dart' show listen;

/// Adds clicks at [times], as loud at the microphone as [gain] says.
Float64List withClicks(Float64List signal, List<double> times, double gain) {
  final out = Float64List.fromList(signal);
  for (final (i, time) in times.indexed) {
    final click = metronomeClick(accent: i == 0);
    final offset = (time * sr).round();
    for (var j = 0; j < click.length && offset + j < out.length; j++) {
      out[offset + j] += click[j] * gain;
    }
  }
  return out;
}

class FakeTrack implements ClickTrack {
  FakeTrack(this.heardDelayUs);

  @override
  final int? heardDelayUs;
  bool stopped = false;
  @override
  void stop() => stopped = true;
}

class FakeEffects implements SessionEffects {
  FakeEffects({this.clickSound = true, int? heardDelayUs})
    : track = FakeTrack(heardDelayUs);

  final FakeTrack track;
  List<bool>? accents;
  int? firstAtUs;
  double? intervalUs;

  @override
  final bool clickSound;
  @override
  ClickTrack playClicks({
    required int firstAtUs,
    required double intervalUs,
    required List<bool> accents,
  }) {
    this.firstAtUs = firstAtUs;
    this.intervalUs = intervalUs;
    this.accents = accents;
    return track;
  }

  @override
  Future<void> playSequence(List<int> notes) async {}
  @override
  int get inputLatencyMs => 80;
  @override
  void recordNote(int note, {required bool missed, int? previous}) {}
}

/// Runs a fast one bar rhythm in real time (the session uses a stopwatch)
/// with every strike heard [lateMs] after its beat was due.
Future<LessonSession> run(
  FakeEffects effects, {
  bool metronome = false,
  int? lateMs,
}) async {
  final events = StreamController<NoteEvent>();
  const bpm = 300;
  final session = LessonSession(
    lesson: lesson('t', 'Test', [
      rhythm('0 4 5 6', bpm: bpm, windowMs: 50),
    ], metronome: metronome),
    events: events.stream,
    effects: effects,
  )..startRhythm();
  final startUs = session.rhythmStartUs!;
  if (lateMs != null) {
    for (final (i, note) in [0, 4, 5, 6].indexed) {
      final at = startUs + i * 60000000 ~/ bpm + lateMs * 1000;
      Timer(
        Duration(microseconds: at - nowUs()),
        () => events.add(
          NoteEvent(
            note: note,
            timeUs: at,
            loudnessDb: -12,
            classification: Classification(
              note: note,
              confidence: 0.95,
              scores: [for (var n = 0; n < 11; n++) n == note ? 0.95 : 0.1],
            ),
          ),
        ),
      );
    }
  }
  await Future<void>.delayed(const Duration(milliseconds: 2600));
  expect(session.phase, ExercisePhase.done);
  session.dispose();
  await events.close();
  return session;
}

void main() {
  test('clicks are not heard as strikes', () async {
    for (final gain in [0.1, 0.5, 1.3]) {
      final silence = render([], seconds: 3);
      final events = await listen(
        withClicks(silence, [0.5, 1.5, 2.5], gain),
        clicking: true,
      );
      expect(events, isEmpty, reason: 'gain $gain');
    }
  });

  test('strikes around a click are heard, at the right time', () async {
    const beats = [0.5, 1.5, 2.5, 3.5];
    // The highest note in the lessons with a metronome is 8.
    const notes = [0, 4, 6, 8];
    for (final offset in [-0.1, -0.05, -0.02, 0.0, 0.02, 0.05, 0.1]) {
      for (final amplitude in [0.15, 0.4]) {
        final strikes = render([
          for (final (i, note) in notes.indexed)
            (note, beats[i] + offset, amplitude),
        ], seconds: 4.5);
        // On a Fairphone the clicks reach the microphone at 1.3 times the
        // amplitude they are played with.
        for (final gain in [0.1, 0.5, 1.3]) {
          final reason = 'gain $gain, offset $offset, amplitude $amplitude';
          final signal = withClicks(strikes, beats, gain);
          final events = await listen(signal, clicking: true);
          expect(events.map((e) => e.note), notes, reason: reason);
          // Timing by position in the signal: the events' timestamps assume
          // it comes in at real speed.
          final filter = LowPass(
            cutoff: NoteInput.clickCutoffHz,
            sampleRate: sr,
          );
          final detected = [
            for (final (note, time) in detect(filter.process(signal)))
              if (note != null && note >= 0) time,
          ];
          expect(detected.length, beats.length, reason: reason);
          for (final (i, time) in detected.indexed) {
            expect(time, closeTo(beats[i] + offset, 0.03), reason: reason);
          }
        }
      }
    }
  });

  test('every note is recognised through the click filter', () {
    for (var note = 0; note < dKurd10.length; note++) {
      final filter = LowPass(cutoff: NoteInput.clickCutoffHz, sampleRate: sr);
      final signal = render([(note, 0.5, 0.4)], seconds: 1.5);
      final result = detect(filter.process(signal));
      expect(result.map((r) => r.$1), [note], reason: 'note $note');
    }
  });

  test('a click is found, silence and strikes are not', () {
    for (final accent in [false, true]) {
      final click = metronomeClick(accent: accent);
      final signal = render([], seconds: 0.35);
      final offset = (0.12 * sr).round();
      for (var i = 0; i < click.length; i++) {
        signal[offset + i] += click[i] * 0.1;
      }
      final at = findToneBurst(signal, clickFrequency(accent: accent), sr);
      expect(at! / sr, closeTo(0.13, 0.008));
    }
    expect(findToneBurst(render([], seconds: 0.35), 1600, sr), isNull);
  });

  group('clicks', () {
    test('go on through the rhythm with a metronome', () async {
      final effects = FakeEffects();
      await run(effects, metronome: true);
      expect(effects.accents, [
        true, false, false, false, // count-in
        true, false, false, false,
      ]);
      expect(effects.intervalUs, 200000);
      expect(effects.track.stopped, isTrue);
    });

    test('stop after the count-in without one', () async {
      final effects = FakeEffects();
      await run(effects);
      expect(effects.accents, [true, false, false, false]);
    });

    test('can be turned off', () async {
      final effects = FakeEffects(clickSound: false);
      await run(effects, metronome: true);
      expect(effects.accents, isNull);
    });
  });

  group('timing', () {
    test('strikes are compared with the clicks that were heard', () async {
      final session = await run(FakeEffects(heardDelayUs: 150000), lateMs: 150);
      expect(session.exerciseCorrect, 4);
      for (final result in session.rhythmResults!) {
        expect(result.offsetMs, closeTo(0, 1));
      }
    });

    test('the latency setting is used when none were', () async {
      final session = await run(FakeEffects(), lateMs: 80);
      expect(session.exerciseCorrect, 4);
      final late = await run(FakeEffects(), lateMs: 150);
      expect(late.exerciseCorrect, 0);
    });
  });

  test('a smaller handpan keeps the metronome', () {
    final adapted = adaptCurriculum(
      dKurd10Curriculum,
      from: dKurd10,
      to: dKurd9,
    );
    expect(adapted.lessonById('a4.l1')!.metronome, isTrue);
    expect(adapted.lessonById('a4.l7')!.metronome, isFalse);
  });
}
