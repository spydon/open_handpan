import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/dsp.dart';
import 'package:open_handpan/audio/note_input.dart';
import 'package:open_handpan/audio/sound_service.dart';
import 'package:open_handpan/curriculum/adapt.dart';
import 'package:open_handpan/curriculum/content/d_kurd_10/curriculum.dart';
import 'package:open_handpan/curriculum/dsl.dart';
import 'package:open_handpan/features/lesson/lesson_session.dart';
import 'package:open_handpan/instrument/scales/d_kurd.dart';

import 'audio_detection_test.dart' show detect, render, sr;
import 'note_input_test.dart' show listen;

/// Adds ticks at [times], as loud at the microphone as [gain] says.
Float64List withTicks(Float64List signal, List<double> times, double gain) {
  final out = Float64List.fromList(signal);
  for (final (i, time) in times.indexed) {
    final tick = metronomeTick(accent: i == 0);
    final offset = (time * sr).round();
    for (var j = 0; j < tick.length && offset + j < out.length; j++) {
      out[offset + j] += tick[j] * gain;
    }
  }
  return out;
}

class _Effects implements SessionEffects {
  _Effects({this.clickSound = true});

  final clicks = <({bool accent, bool listening})>[];

  @override
  final bool clickSound;
  @override
  Future<void> click({required bool accent, required bool listening}) async =>
      clicks.add((accent: accent, listening: listening));
  @override
  Future<void> playSequence(List<int> notes) async {}
  @override
  int get inputLatencyMs => 0;
  @override
  void recordNote(int note, {required bool missed, int? previous}) {}
}

/// Runs a fast one bar rhythm in real time (the session uses a stopwatch).
Future<List<({bool accent, bool listening})>> run({
  required bool metronome,
  bool clickSound = true,
}) async {
  final effects = _Effects(clickSound: clickSound);
  final events = StreamController<NoteEvent>();
  final session = LessonSession(
    lesson: lesson('t', 'Test', [
      rhythm('0 0 0 0', bpm: 600),
    ], metronome: metronome),
    events: events.stream,
    effects: effects,
  )..startRhythm();
  await Future<void>.delayed(const Duration(milliseconds: 1800));
  expect(session.phase, ExercisePhase.done);
  session.dispose();
  await events.close();
  return effects.clicks;
}

void main() {
  test('ticks are not heard as strikes', () async {
    for (final gain in [0.1, 0.5, 1.0]) {
      final silence = render([], seconds: 3);
      final events = await listen(
        withTicks(silence, [0.5, 1.5, 2.5], gain),
        ticking: true,
      );
      expect(events, isEmpty, reason: 'gain $gain');
    }
  });

  test('strikes around a tick are heard, at the right time', () async {
    const beats = [0.5, 1.5, 2.5, 3.5];
    const notes = [0, 4, 6, 9];
    for (final offset in [-0.1, -0.05, -0.02, 0.0, 0.02, 0.05, 0.1]) {
      for (final amplitude in [0.15, 0.4]) {
        final strikes = render([
          for (final (i, note) in notes.indexed)
            (note, beats[i] + offset, amplitude),
        ], seconds: 4.5);
        for (final gain in [0.1, 0.5, 1.0]) {
          final signal = withTicks(strikes, beats, gain);
          final events = await listen(signal, ticking: true);
          expect(
            events.map((e) => e.note),
            notes,
            reason: 'gain $gain, offset $offset, amplitude $amplitude',
          );
          // Timing by position in the signal: the events' timestamps assume
          // it comes in at real speed.
          final filter = LowPass(
            cutoff: NoteInput.tickCutoffHz,
            sampleRate: sr,
          );
          final detected = [
            for (final (note, time) in detect(filter.process(signal)))
              if (note != null && note >= 0) time,
          ];
          expect(detected.length, beats.length);
          for (final (i, time) in detected.indexed) {
            expect(
              time,
              closeTo(beats[i] + offset, 0.03),
              reason: 'gain $gain, offset $offset, amplitude $amplitude',
            );
          }
        }
      }
    }
  });

  group('clicks', () {
    test('go on through the rhythm with a metronome', () async {
      final clicks = await run(metronome: true);
      expect(clicks.map((c) => c.accent), [
        true, false, false, false, // count-in
        true, false, false, false,
      ]);
      expect(clicks.every((c) => c.listening), isTrue);
    });

    test('stop after the count-in without one', () async {
      final clicks = await run(metronome: false);
      expect(clicks.map((c) => c.accent), [true, false, false, false]);
      expect(clicks.any((c) => c.listening), isFalse);
    });

    test('can be turned off', () async {
      final clicks = await run(metronome: true, clickSound: false);
      expect(clicks, isEmpty);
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
