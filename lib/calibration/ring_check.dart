import 'dart:math' as math;
import 'dart:typed_data';

import '../audio/dsp.dart';

/// Result of [checkRinging].
class RingCheck {
  const RingCheck({
    required this.rings,
    required this.reason,
    this.prominenceDb = 0,
    this.driftCents = 0,
    this.decayDb = 0,
  });

  final bool rings;

  /// Why the sound was rejected (or 'ok'), for logs.
  final String reason;

  /// Weakest peak over the spectrum's median level.
  final double prominenceDb;

  /// Largest pitch deviation from the median pitch.
  final double driftCents;

  /// Level change of the peak from the first to the last window.
  final double decayDb;

  @override
  String toString() =>
      '$reason (prominence ${prominenceDb.toStringAsFixed(0)} dB, '
      'drift ${driftCents.toStringAsFixed(0)} cents, '
      'decay ${decayDb.toStringAsFixed(0)} dB)';
}

/// How many samples after the onset [checkRinging] needs.
int ringCheckLength(double sampleRate) =>
    (_skipSeconds * sampleRate).round() +
    _window +
    (_steps - 1) * (_hopSeconds * sampleRate).round();

const _window = 8192;
const _skipSeconds = 0.03;
const _hopSeconds = 0.05;
const _steps = 10;

/// Whether [samples] (starting at an onset) ring at [frequency] the way a
/// struck note does: a clear peak at a steady pitch that fades slowly, for
/// about 0.7 s.
///
/// Typing and knocks have no lasting peak, and speech glides in pitch and
/// stops within a syllable, so neither passes, even when loud.
RingCheck checkRinging(
  Float64List samples,
  double frequency,
  double sampleRate, {
  double searchCents = 60,
  double minProminenceDb = 25,
  double maxDriftCents = 20,
  double maxFadeDb = 20,
  double maxGrowthDb = 6,
}) {
  if (samples.length < ringCheckLength(sampleRate)) {
    return const RingCheck(rings: false, reason: 'too short');
  }
  final skip = (_skipSeconds * sampleRate).round();
  final hop = (_hopSeconds * sampleRate).round();
  final binWidth = sampleRate / _window;
  final lo = (80 / binWidth).floor();
  final hi = (2500 / binWidth).ceil();
  final pitches = <double>[];
  final levels = <double>[];
  var prominence = double.infinity;
  for (var i = 0; i < _steps; i++) {
    final start = skip + i * hop;
    final mags = magnitudeSpectrum(
      Float64List.sublistView(samples, start, start + _window),
    );
    final peak = refinePeak(
      mags,
      _window,
      sampleRate,
      frequency,
      cents: searchCents,
    );
    if (peak == null) return const RingCheck(rings: false, reason: 'no peak');
    final bin = (peak / binWidth).round();
    final level = math.max(mags[bin - 1], math.max(mags[bin], mags[bin + 1]));
    final band = mags.sublist(lo, math.min(hi, mags.length))..sort();
    final median = band[band.length ~/ 2];
    prominence = math.min(prominence, _db(level / (median + 1e-12)));
    pitches.add(peak);
    levels.add(level);
  }
  final sorted = [...pitches]..sort();
  final middle = sorted[sorted.length ~/ 2];
  var drift = 0.0;
  for (final p in pitches) {
    drift = math.max(drift, centsBetween(middle, p).abs());
  }
  final decay = _db(levels.last / (levels.first + 1e-12));
  final String reason;
  if (prominence < minProminenceDb) {
    reason = 'no clear tone';
  } else if (drift > maxDriftCents) {
    reason = 'pitch moves';
  } else if (decay < -maxFadeDb) {
    reason = 'fades too fast';
  } else if (decay > maxGrowthDb) {
    reason = 'grows';
  } else {
    reason = 'ok';
  }
  return RingCheck(
    rings: reason == 'ok',
    reason: reason,
    prominenceDb: prominence,
    driftCents: drift,
    decayDb: decay,
  );
}

double _db(double ratio) => 20 * math.log(ratio) / math.ln10;
