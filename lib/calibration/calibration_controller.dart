import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../audio/dsp.dart';
import '../audio/note_input.dart';
import '../audio/onset_analyzer.dart';
import '../instrument/handpan_scale.dart';
import 'calibration_profile.dart';
import 'ring_check.dart';

enum CalibrationStep { intro, quiet, notes, taks, done }

/// Result of checking one strike against the expected note.
class NoteCapture {
  const NoteCapture({
    required this.cents,
    required this.template,
    this.frequency = 0,
    this.multiple = 1,
  });

  /// Deviation from equal temperament (A4 = 440 Hz).
  final double cents;
  final Float64List? template;

  /// The frequency of the peak that matched (fundamental or octave).
  final double frequency;

  /// 1 if [frequency] is the fundamental, 2 if it is the octave.
  final int multiple;
}

/// The note template of a strike at [onset] in [samples]: the spectrum the
/// strike added in an 8192 sample window, as the analyzer computes it for
/// well separated strikes. Null if [samples] does not reach far enough.
Float64List? strikeTemplate(
  Float64List samples,
  int onset,
  double sampleRate, {
  int window = 8192,
}) {
  final start = onset + (0.005 * sampleRate).round();
  if (onset - window < 0 || start + window > samples.length) return null;
  final added = addedMagnitudes(
    Float64List.sublistView(samples, start, start + window),
    Float64List.sublistView(samples, onset - window, onset),
  );
  return normalizeFeature(logSpectrum(added, window, sampleRate));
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
      frequency: peak,
      multiple: multiple,
    );
  }
  return null;
}

/// One capture from several strikes of the same note: the median tuning
/// and the average template. Null if there are none.
NoteCapture? combineStrikes(List<NoteCapture> strikes) {
  if (strikes.isEmpty) return null;
  double median(Iterable<double> values) {
    final sorted = values.toList()..sort();
    return sorted[sorted.length ~/ 2];
  }

  final templates = [for (final s in strikes) ?s.template];
  return NoteCapture(
    cents: median(strikes.map((s) => s.cents)),
    template: templates.isEmpty ? null : averageFeatures(templates),
    frequency: median(strikes.map((s) => s.frequency)),
    multiple: strikes.first.multiple,
  );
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

  /// Each note is struck this many times; averaging the strikes gives a
  /// template with less of the room and of other notes in it.
  static const strikesPerNote = 3;

  /// Strikes of the current note so far.
  final List<NoteCapture> strikes = [];
  final List<double> loudness = [];
  final List<Float64List> takFeatures = [];
  double noiseFloorDb = -60;
  CalibrationProfile? result;

  StreamSubscription<(OnsetAnalysis, int)>? _subscription;
  StreamSubscription<(int, Float64List)>? _samplesSubscription;

  /// The last few seconds of microphone input; `_recent[0]` is sample
  /// `_recentStart`.
  Float64List _recent = Float64List(0);
  int _recentStart = 0;

  /// A strike that sounds like the expected note, waiting for enough audio
  /// to check that it rings like one.
  ({OnsetAnalysis analysis, NoteCapture capture})? _candidate;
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
        _samplesSubscription = input.sampleChunks.listen(_onSamples);
      }
    });
  }

  void _onSamples((int, Float64List) chunk) {
    final (start, samples) = chunk;
    final end = _recentStart + _recent.length;
    if (start != end) {
      // The stream restarted (or this is the first chunk).
      _recent = Float64List(0);
      _recentStart = start;
      _candidate = null;
    }
    final keep = (3 * input.sampleRate).round();
    final total = _recent.length + samples.length;
    final drop = math.max(0, total - keep);
    final next = Float64List(total - drop);
    if (drop < _recent.length) {
      next.setRange(0, _recent.length - drop, _recent, drop);
    }
    next.setRange(next.length - samples.length, next.length, samples);
    _recent = next;
    _recentStart += drop;
    _checkCandidate();
  }

  /// Accepts the candidate strike once it has rung long enough to tell it
  /// from typing, talking or a knock.
  void _checkCandidate() {
    final candidate = _candidate;
    if (candidate == null || step != CalibrationStep.notes) return;
    final from = candidate.analysis.sampleIndex - _recentStart;
    final length = ringCheckLength(input.sampleRate);
    if (from < 0) {
      _candidate = null;
      return;
    }
    if (from + length > _recent.length) return;
    _candidate = null;
    final check = checkRinging(
      Float64List.sublistView(_recent, from, from + length),
      candidate.capture.frequency,
      input.sampleRate,
    );
    if (audioLogging) {
      debugPrint('calibration ${scale[noteIndex].name}: $check');
    }
    if (!check.rings) {
      retry = true;
      notifyListeners();
      return;
    }
    // The template always comes from the same long window, however the
    // strike was analysed (a quick second onset shortens that window).
    final template =
        strikeTemplate(_recent, from, input.sampleRate) ??
        candidate.capture.template;
    final share = template == null
        ? 0.0
        : partialShare(
            template,
            candidate.capture.frequency / candidate.capture.multiple,
          );
    if (audioLogging) {
      debugPrint(
        'calibration ${scale[noteIndex].name}: template share '
        '${share.toStringAsFixed(2)}',
      );
    }
    if (share < minTemplatePartialShare) {
      // Mostly noise or another note: ask for the note again.
      retry = true;
      notifyListeners();
      return;
    }
    strikes.add(
      NoteCapture(
        cents: candidate.capture.cents,
        template: template,
        frequency: candidate.capture.frequency,
        multiple: candidate.capture.multiple,
      ),
    );
    loudness.add(candidate.analysis.loudnessDb);
    retry = false;
    lastHeard = noteIndex;
    notifyListeners();
    // Let the note ring a little before the next strike.
    _waiting = true;
    _timer = Timer(const Duration(milliseconds: 900), () {
      _waiting = false;
      lastHeard = null;
      if (strikes.length >= strikesPerNote) _nextNote();
      notifyListeners();
    });
  }

  /// Combines the strikes of the current note and moves on to the next.
  void _nextNote() {
    captures.add(combineStrikes(strikes));
    strikes.clear();
    _candidate = null;
    noteIndex++;
    if (noteIndex >= scale.length) step = CalibrationStep.taks;
  }

  void _onAnalysis((OnsetAnalysis, int) event) {
    if (_waiting) return;
    final (analysis, _) = event;
    if (analysis.loudnessDb < noiseFloorDb + 12) return;
    switch (step) {
      case CalibrationStep.notes:
        if (_candidate != null) return;
        final note = scale[noteIndex];
        final capture = analyseCapture(analysis, note, input.sampleRate);
        if (capture == null) {
          retry = true;
          notifyListeners();
          return;
        }
        _candidate = (analysis: analysis, capture: capture);
        _checkCandidate();
      case CalibrationStep.taks:
        // Taps on the shell are short, so only their loudness tells them
        // from typing: they should be about as loud as the notes.
        final notes = [...loudness]..sort();
        final normal = notes.isEmpty ? -12.0 : notes[notes.length ~/ 2];
        if (analysis.loudnessDb < normal - 20) return;
        takFeatures.add(analysis.transientFeature);
        notifyListeners();
        if (takFeatures.length >= 3) _finish();
      default:
        break;
    }
  }

  /// Skips the current note (e.g. it is not detected); uses defaults for it.
  /// Strikes that were already heard are still used.
  void skipNote() {
    if (step != CalibrationStep.notes || _waiting) return;
    retry = false;
    _nextNote();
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
    _samplesSubscription?.cancel();
    _samplesSubscription = null;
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
    _samplesSubscription?.cancel();
    _releaseInput();
    if (_started) input.calibration = restoreTo ?? _previous;
    super.dispose();
  }
}
