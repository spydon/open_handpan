import 'dart:typed_data';

import '../calibration/calibration_profile.dart';
import '../curriculum/models.dart' show tak;
import '../instrument/handpan_scale.dart';
import 'dsp.dart';
import 'onset_analyzer.dart';

class Classification {
  const Classification({
    required this.note,
    required this.confidence,
    required this.scores,
  });

  /// Scale index, [tak], or null if nothing matched well enough.
  final int? note;
  final double confidence;

  /// Similarity per note (scale index order); the tak score is last.
  final List<double> scores;
}

/// Classifies onsets as one of the notes of a scale (or a tak) by comparing
/// their spectrum to per-note templates. Constraining the answer to the
/// known notes avoids the octave errors of a free pitch tracker.
class NoteClassifier {
  NoteClassifier({
    required this.scale,
    required this.sampleRate,
    this.calibration,
    this.minConfidence = 0.45,
    this.minTakConfidence = 0.6,
    this.maxNoteDecayDbPerSecond = 90,
  });

  final HandpanScale scale;
  final double sampleRate;
  final CalibrationProfile? calibration;
  final double minConfidence;
  final double minTakConfidence;

  /// Sounds fading faster than this are not notes. Recorded handpan strikes
  /// fade by up to ~55 dB/s right after the attack (the ding fastest),
  /// typing clicks by 140 or more.
  final double maxNoteDecayDbPerSecond;

  final Map<int, List<Float64List>> _templateCache = {};
  late final Float64List _takTemplate =
      calibration?.takTemplate ?? flatTemplate();

  double frequencyOf(int note) {
    final cents = calibration?.centsOffsets.elementAtOrNull(note) ?? 0;
    return midiToFrequency(scale[note].midi + cents / 100);
  }

  List<Float64List> templatesFor(int windowLength) =>
      _templateCache.putIfAbsent(windowLength, () {
        final recorded =
            calibration != null &&
                calibration!.templateWindow == windowLength &&
                calibration!.sampleRate == sampleRate
            ? calibration!.templates
            : null;
        return [
          for (var i = 0; i < scale.length; i++)
            _usable(recorded?.elementAtOrNull(i), i) ??
                syntheticTemplate(
                  frequencyOf(i),
                  sampleRate: sampleRate,
                  windowLength: windowLength,
                ),
        ];
      });

  /// A recorded template, unless it was mostly noise (e.g. recorded while
  /// another note was still ringing): then it would match almost anything.
  Float64List? _usable(Float64List? template, int note) =>
      template != null &&
          partialShare(template, frequencyOf(note)) >= minTemplatePartialShare
      ? template
      : null;

  Classification classify(OnsetAnalysis analysis) {
    final templates = templatesFor(analysis.windowLength);
    final scores = [
      for (final t in templates) dot(analysis.feature, t),
      dot(analysis.transientFeature, _takTemplate),
    ];
    var best = 0;
    for (var i = 1; i < templates.length; i++) {
      if (scores[i] > scores[best]) best = i;
    }
    final takScore = scores.last;
    // Typing, knocks and other clicks can have a pitch, but unlike a struck
    // note they stop ringing almost immediately.
    final rings = analysis.decayDbPerSecond <= maxNoteDecayDbPerSecond;
    if (rings && scores[best] >= minConfidence) {
      return Classification(
        note: best,
        confidence: scores[best],
        scores: scores,
      );
    }
    // Nothing tonal: a broadband attack is a percussive hit.
    return Classification(
      note: takScore >= minTakConfidence ? tak : null,
      confidence: takScore >= minTakConfidence ? takScore : scores[best],
      scores: scores,
    );
  }
}

/// Whether a classification should count as the [expected] note.
///
/// Re-striking a note that is still ringing can partially cancel its own
/// vibration, so the energy added by the strike may not look like the note.
/// When the same note is expected again, a weaker match is accepted.
bool matchesExpected(
  Classification c,
  int expected, {
  int? previousExpected,
  double restrikeConfidence = 0.3,
}) {
  if (c.note == expected) return true;
  if (expected < 0 || previousExpected != expected) return false;
  return c.scores[expected] >= restrikeConfidence;
}

/// How a heard sound compares to the note the player was asked for.
enum Judgement {
  /// The expected note (or tak).
  correct,

  /// Clearly a different note: a mistake.
  wrong,

  /// Probably a different note, but not clearly enough to count it against
  /// the player; they should just try again.
  unsure,
}

/// Judges [c] against the [expected] note (or [tak]).
///
/// Nothing counts as a mistake unless the classifier is sure: the heard note
/// must match its template with at least [sureConfidence], and the expected
/// note must score at least [sureMargin] lower. Strikes on a phone microphone
/// often match two neighbouring notes almost equally well, and punishing the
/// player for the classifier's doubt is worse than letting them retry.
Judgement judgeClassification(
  Classification c,
  int expected, {
  int? previousExpected,
  double sureConfidence = 0.8,
  double sureMargin = 0.2,
}) {
  if (matchesExpected(c, expected, previousExpected: previousExpected)) {
    return Judgement.correct;
  }
  final note = c.note;
  if (note == null) return Judgement.unsure;
  final noteCount = c.scores.length - 1;
  if (note == tak) {
    // A tak was heard but a note was expected: wrong only if nothing about
    // the sound resembles that note.
    return c.confidence >= sureConfidence &&
            c.scores[expected] < c.confidence - 2 * sureMargin
        ? Judgement.wrong
        : Judgement.unsure;
  }
  if (c.confidence < sureConfidence) return Judgement.unsure;
  // A tak was expected: any clear note is a mistake.
  if (expected < 0 || expected >= noteCount) return Judgement.wrong;
  return c.confidence - c.scores[expected] >= sureMargin
      ? Judgement.wrong
      : Judgement.unsure;
}
