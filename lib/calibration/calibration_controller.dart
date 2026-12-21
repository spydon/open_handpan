import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../audio/dsp.dart';
import '../audio/note_input.dart';
import '../audio/onset_analyzer.dart';
import '../instrument/handpan_scale.dart';
import 'calibration_profile.dart';

enum CalibrationStep { intro, quiet, notes, taks, done }

/// Result of checking one strike against the expected note.
class NoteCapture {
  const NoteCapture({required this.cents, required this.template});

  /// Deviation from equal temperament (A4 = 440 Hz).
  final double cents;
  final Float64List? template;
}

/// Checks a strike for [note]: the fundamental (or, for notes with a weak
/// fundamental, the octave) must be within [maxCents] of the expected pitch.
NoteCapture? analyseCapture(
  OnsetAnalysis analysis,
  HandpanNote note,
  double sampleRate, {
  double maxCents = 80,
  int templateWindow = 8192,
}) {
  final mags = analysis.magnitudes;
  final n = analysis.windowLength;
  var strongest = 0.0;
  final binWidth = sampleRate / n;
  for (
    var k = (90 / binWidth).floor();
    k < math.min(mags.length, (2500 / binWidth).ceil());
    k++
  ) {
    strongest = math.max(strongest, mags[k]);
  }
  if (strongest <= 0) return null;
  for (final multiple in [1, 2]) {
    final expected = note.frequency * multiple;
    final peak = refinePeak(mags, n, sampleRate, expected, cents: maxCents);
    if (peak == null) continue;
    final bin = (peak / binWidth).round().clamp(0, mags.length - 1);
    if (mags[bin] < strongest * 0.25) continue;
    final cents = centsBetween(expected, peak);
    if (cents.abs() > maxCents) continue;
    return NoteCapture(
      cents: cents,
      template: n == templateWindow ? analysis.feature : null,
    );
  }
  return null;
}

/// Averages and normalises feature vectors.
Float64List averageFeatures(List<Float64List> features) {
  final out = Float64List(features.first.length);
  for (final f in features) {
    for (var i = 0; i < out.length; i++) {
      out[i] += f[i] * f[i];
    }
  }
  // Features are sqrt-compressed; square back before re-normalising.
  return normalizeFeature(out);
}

/// Guides the player through measuring the room noise, striking every note
/// once and tapping the shell.
class CalibrationController extends ChangeNotifier {
  CalibrationController({required this.input, required this.scale});

  final NoteInput input;
  final HandpanScale scale;

  CalibrationStep step = CalibrationStep.intro;
  int noteIndex = 0;
  bool retry = false;
  int? lastHeard;
  final List<NoteCapture?> captures = [];
  final List<double> loudness = [];
  final List<Float64List> takFeatures = [];
  double noiseFloorDb = -60;
  CalibrationProfile? result;

  StreamSubscription<(OnsetAnalysis, int)>? _subscription;
  Timer? _timer;
  bool _waiting = false;
  bool _started = false;
  bool _acquired = false;
  bool _disposed = false;
  CalibrationProfile? _previous;

  /// The profile the input should use when calibration is left. Set this to
  /// the [result] once it has been saved.
  CalibrationProfile? restoreTo;

  Future<void> begin() async {
    if (_started) return;
    _started = true;
    // Measure without the gates of an earlier calibration (e.g. one made in
    // a noisier room would hide quiet strikes).
    _previous = restoreTo = input.calibration;
    input.calibration = null;
    _acquired = true;
    await input.acquire();
    if (_disposed) return;
    step = CalibrationStep.quiet;
    notifyListeners();
    final levels = <double>[];
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      levels.add(input.level.value);
      if (levels.length >= 40) {
        timer.cancel();
        levels.sort();
        noiseFloorDb = levels[levels.length ~/ 2].clamp(-80.0, -30.0);
        step = CalibrationStep.notes;
        notifyListeners();
        _subscription?.cancel();
        _subscription = input.analyses.listen(_onAnalysis);
      }
    });
  }

  void _onAnalysis((OnsetAnalysis, int) event) {
    if (_waiting) return;
    final (analysis, _) = event;
    if (analysis.loudnessDb < noiseFloorDb + 12) return;
    switch (step) {
      case CalibrationStep.notes:
        final note = scale[noteIndex];
        final capture = analyseCapture(analysis, note, input.sampleRate);
        if (capture == null) {
          retry = true;
          notifyListeners();
          return;
        }
        captures.add(capture);
        loudness.add(analysis.loudnessDb);
        retry = false;
        lastHeard = noteIndex;
        notifyListeners();
        // Let the note ring a little before the next one.
        _waiting = true;
        _timer = Timer(const Duration(milliseconds: 900), () {
          _waiting = false;
          lastHeard = null;
          noteIndex++;
          if (noteIndex >= scale.length) step = CalibrationStep.taks;
          notifyListeners();
        });
      case CalibrationStep.taks:
        takFeatures.add(analysis.transientFeature);
        notifyListeners();
        if (takFeatures.length >= 3) _finish();
      default:
        break;
    }
  }

  /// Skips the current note (e.g. it is not detected); uses defaults for it.
  void skipNote() {
    if (step != CalibrationStep.notes) return;
    captures.add(null);
    noteIndex++;
    retry = false;
    if (noteIndex >= scale.length) step = CalibrationStep.taks;
    notifyListeners();
  }

  void skipTaks() => _finish();

  /// Notes that were not recognised or far off the expected pitch.
  int get offNotes => captures.where((c) => c == null).length;

  void _finish() {
    final cents = [for (final c in captures) c?.cents ?? 0.0];
    final known = cents.where((c) => c != 0).toList()..sort();
    final median = known.isEmpty ? 0.0 : known[known.length ~/ 2];
    loudness.sort();
    result = CalibrationProfile(
      scaleId: scale.id,
      // Notes that were skipped get the instrument's overall tuning.
      centsOffsets: [for (final c in captures) c?.cents ?? median],
      templates: [for (final c in captures) c?.template],
      templateWindow: 8192,
      sampleRate: input.sampleRate,
      takTemplate: takFeatures.isEmpty ? null : averageFeatures(takFeatures),
      noiseFloorDb: noiseFloorDb,
      normalLevelDb: loudness.isEmpty ? -25 : loudness[loudness.length ~/ 2],
    );
    step = CalibrationStep.done;
    _timer?.cancel();
    _subscription?.cancel();
    _subscription = null;
    _releaseInput();
    notifyListeners();
  }

  void _releaseInput() {
    if (!_acquired) return;
    _acquired = false;
    unawaited(input.release());
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _subscription?.cancel();
    _releaseInput();
    if (_started) input.calibration = restoreTo ?? _previous;
    super.dispose();
  }
}
