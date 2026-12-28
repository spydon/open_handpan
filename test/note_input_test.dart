// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/note_classifier.dart';
import 'package:open_handpan/audio/note_input.dart';
import 'package:open_handpan/curriculum/models.dart' show tak;
import 'package:open_handpan/instrument/scales/d_kurd.dart';

import 'audio_detection_test.dart' show render, sr;

Future<List<NoteEvent>> listen(
  Float64List signal, {
  bool clicking = false,
}) async {
  final input = NoteInput(scale: dKurd10)..startForTest(sr);
  if (clicking) input.filterClicks();
  final events = <NoteEvent>[];
  final subscription = input.events.listen(events.add);
  for (var i = 0; i < signal.length; i += 1024) {
    input.process(
      Float64List.sublistView(signal, i, math.min(i + 1024, signal.length)),
    );
  }
  await pumpEventQueue();
  await subscription.cancel();
  input.dispose();
  return events;
}

Classification heard(int note, double confidence) => Classification(
  note: note,
  confidence: confidence,
  scores: List.filled(11, confidence),
);

void main() {
  test('soft strikes are heard, but marked faint', () async {
    final events = await listen(render([(0, 0.5, 0.07)], seconds: 1.5));
    expect(events.map((e) => e.note), [0]);
    expect(events.single.faint, isTrue);
  });

  test('normal strikes are not faint', () async {
    final events = await listen(render([(0, 0.5, 0.4)], seconds: 1.5));
    expect(events.map((e) => e.note), [0]);
    expect(events.single.faint, isFalse);
  });

  test('a faint, vague match is handling noise, a clear one a note', () {
    // Moving the phone on a Fairphone: the ding at 0.51 and 0.57.
    expect(NoteInput.isHandlingNoise(heard(0, 0.51)), isTrue);
    expect(NoteInput.isHandlingNoise(heard(0, 0.57)), isTrue);
    // Soft strikes in a lesson on the same phone.
    expect(NoteInput.isHandlingNoise(heard(9, 0.95)), isFalse);
    expect(NoteInput.isHandlingNoise(heard(7, 0.98)), isFalse);
    expect(NoteInput.isHandlingNoise(heard(tak, 0.6)), isFalse);
  });
}
