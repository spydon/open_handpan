import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fftea/fftea.dart';

import '../instrument/handpan_scale.dart';

/// Log-frequency spectrum settings shared by analysis and templates.
abstract final class LogBins {
  /// A2, 110 Hz.
  static const double lowMidi = 45;

  /// ~E7, 2637 Hz.
  static const double highMidi = 100;
  static const int binsPerSemitone = 3;

  /// (highMidi - lowMidi) * binsPerSemitone + 1
  static const int count = 166;

  static double midiOf(int bin) => lowMidi + bin / binsPerSemitone;
}

final Map<int, FFT> _ffts = {};
final Map<int, Float64List> _windows = {};

Float64List hann(int length) => _windows.putIfAbsent(length, () {
  final w = Float64List(length);
  for (var i = 0; i < length; i++) {
    w[i] = 0.5 - 0.5 * math.cos(2 * math.pi * i / (length - 1));
  }
  return w;
});

/// Magnitude spectrum (length n/2+1) of [samples] (length n, power of two)
/// with a Hann window, normalised so a full-scale sine has magnitude ~1.
Float64List magnitudeSpectrum(Float64List samples) {
  final n = samples.length;
  final fft = _ffts.putIfAbsent(n, () => FFT(n));
  final window = hann(n);
  final windowed = Float64List(n);
  for (var i = 0; i < n; i++) {
    windowed[i] = samples[i] * window[i];
  }
  final mags = fft.realFft(windowed).discardConjugates().magnitudes();
  final scale = 4 / n;
  for (var i = 0; i < mags.length; i++) {
    mags[i] *= scale;
  }
  return mags;
}

/// Converts a linear magnitude spectrum into [LogBins] (max-pooled).
Float64List logSpectrum(Float64List mags, int fftSize, double sampleRate) {
  final out = Float64List(LogBins.count);
  final binWidth = sampleRate / fftSize;
  final half = 0.5 / LogBins.binsPerSemitone;
  for (var j = 0; j < LogBins.count; j++) {
    final midi = LogBins.midiOf(j);
    final lo = midiToFrequency(midi - half) / binWidth;
    final hi = midiToFrequency(midi + half) / binWidth;
    final kLo = lo.ceil();
    final kHi = math.min(hi.floor(), mags.length - 1);
    double value;
    if (kLo <= kHi) {
      value = 0;
      for (var k = kLo; k <= kHi; k++) {
        if (mags[k] > value) value = mags[k];
      }
    } else {
      final center = midiToFrequency(midi) / binWidth;
      final k = center.floor();
      final t = center - k;
      value = k + 1 < mags.length ? mags[k] * (1 - t) + mags[k + 1] * t : 0;
    }
    out[j] = value;
  }
  return out;
}

/// sqrt-compresses and L2-normalises a feature vector (in place) so that
/// cosine similarity becomes a dot product.
Float64List normalizeFeature(Float64List v) {
  var norm = 0.0;
  for (var i = 0; i < v.length; i++) {
    v[i] = math.sqrt(math.max(0, v[i]));
    norm += v[i] * v[i];
  }
  norm = math.sqrt(norm);
  if (norm > 0) {
    for (var i = 0; i < v.length; i++) {
      v[i] /= norm;
    }
  }
  return v;
}

double dot(Float64List a, Float64List b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

/// Relative partial amplitudes of a handpan note: fundamental, octave and
/// compound fifth (octave + fifth = 3x the fundamental).
const handpanPartials = <(double ratio, double amplitude)>[
  (1, 1.0),
  (2, 0.7),
  (3, 0.35),
];

/// Renders a handpan-like tone (used for templates, tests and playback).
Float64List synthesizeNote(
  double frequency, {
  required double sampleRate,
  required int length,
  double amplitude = 0.5,
  double decaySeconds = 1.2,
  int offset = 0,
  List<(double, double)> partials = handpanPartials,
}) {
  final out = Float64List(length);
  final attack = (0.004 * sampleRate).round();
  for (var i = 0; i < length; i++) {
    final t = (i + offset) / sampleRate;
    var v = 0.0;
    for (final (ratio, amp) in partials) {
      // Higher partials decay faster.
      final decay = math.exp(-t * ratio / decaySeconds);
      v += amp * decay * math.sin(2 * math.pi * frequency * ratio * t);
    }
    final env = i + offset < attack ? (i + offset) / attack : 1.0;
    out[i] = amplitude * env * v / 2;
  }
  return out;
}

/// Feature template of a synthetic note, as seen by the analyzer with an
/// analysis window of [windowLength] samples.
Float64List syntheticTemplate(
  double frequency, {
  required double sampleRate,
  required int windowLength,
}) {
  final signal = synthesizeNote(
    frequency,
    sampleRate: sampleRate,
    length: windowLength,
    offset: (0.005 * sampleRate).round(),
  );
  // Widen the peaks by one bin (a third of a semitone) on each side so an
  // uncalibrated instrument tuned slightly off (e.g. A4 = 432 Hz) still
  // matches.
  return normalizeFeature(
    dilate(logSpectrum(magnitudeSpectrum(signal), windowLength, sampleRate)),
  );
}

/// Max filter over neighbouring bins.
Float64List dilate(Float64List v, {int radius = 1}) {
  final out = Float64List(v.length);
  for (var i = 0; i < v.length; i++) {
    var m = v[i];
    for (var d = -radius; d <= radius; d++) {
      final j = i + d;
      if (j >= 0 && j < v.length && v[j] > m) m = v[j];
    }
    out[i] = m;
  }
  return out;
}

/// Template for percussive hits: broadband energy.
Float64List flatTemplate() => normalizeFeature(
  Float64List(LogBins.count)..fillRange(0, LogBins.count, 1),
);

double rmsDb(Float64List samples, [int start = 0, int? end]) {
  end ??= samples.length;
  if (end <= start) return -120;
  var sum = 0.0;
  for (var i = start; i < end; i++) {
    sum += samples[i] * samples[i];
  }
  return energyToDb(sum / (end - start));
}

double energyToDb(double meanSquare) =>
    meanSquare <= 1e-12 ? -120 : 10 * math.log(meanSquare) / math.ln10;

/// Refines the frequency of the strongest peak within [cents] of [expected]
/// using parabolic interpolation. Returns null if there is no clear peak.
double? refinePeak(
  Float64List mags,
  int fftSize,
  double sampleRate,
  double expected, {
  double cents = 70,
}) {
  final binWidth = sampleRate / fftSize;
  final factor = math.pow(2, cents / 1200).toDouble();
  final kLo = math.max(1, (expected / factor / binWidth).floor());
  final kHi = math.min(mags.length - 2, (expected * factor / binWidth).ceil());
  if (kLo > kHi) return null;
  var best = kLo;
  for (var k = kLo; k <= kHi; k++) {
    if (mags[k] > mags[best]) best = k;
  }
  if (mags[best] <= 0) return null;
  final a = mags[best - 1], b = mags[best], c = mags[best + 1];
  final denominator = a - 2 * b + c;
  final shift = denominator == 0 ? 0.0 : 0.5 * (a - c) / denominator;
  return (best + shift.clamp(-0.5, 0.5)) * binWidth;
}

double centsBetween(double from, double to) =>
    1200 * math.log(to / from) / math.ln2;

/// Positive spectral difference between [post] and [pre] (equal length):
/// the energy a strike added.
Float64List addedMagnitudes(Float64List post, Float64List pre) {
  final postMags = magnitudeSpectrum(post);
  final preMags = magnitudeSpectrum(pre);
  final added = Float64List(postMags.length);
  for (var k = 0; k < added.length; k++) {
    final d = postMags[k] - preMags[k];
    added[k] = d > 0 ? d : 0;
  }
  return added;
}

/// Share of a feature's energy (0..1) within [semitones] of the first three
/// partials of [frequency]. A good note template has most of its energy
/// there; one recorded over noise or another ringing note does not.
double partialShare(
  Float64List feature,
  double frequency, {
  double semitones = 0.7,
}) {
  var total = 0.0, own = 0.0;
  final midi = frequencyToMidi(frequency);
  for (var j = 0; j < feature.length; j++) {
    final e = feature[j] * feature[j];
    total += e;
    final m = LogBins.midiOf(j);
    for (final partial in const [0.0, 12.0, 19.02]) {
      if ((m - midi - partial).abs() <= semitones) {
        own += e;
        break;
      }
    }
  }
  return total == 0 ? 0 : own / total;
}

/// Templates with less of their energy on their own partials than this are
/// mostly noise and are not used.
const minTemplatePartialShare = 0.3;

/// A very steep low-pass filter (two 8th order Butterworth filters in a row)
/// that keeps its state between blocks of samples.
class LowPass {
  LowPass({required double cutoff, required double sampleRate})
    : _stages = [
        for (var i = 0; i < 2; i++)
          for (final q in const [0.5098, 0.6013, 0.9000, 2.5629])
            _Biquad.lowPass(cutoff, sampleRate, q),
      ];

  final List<_Biquad> _stages;

  Float64List process(Float64List samples) {
    final out = Float64List.fromList(samples);
    for (final stage in _stages) {
      stage.process(out);
    }
    return out;
  }
}

class _Biquad {
  _Biquad._(this._b0, this._b1, this._a1, this._a2);

  factory _Biquad.lowPass(double cutoff, double sampleRate, double q) {
    final w = 2 * math.pi * cutoff / sampleRate;
    final alpha = math.sin(w) / (2 * q);
    final a0 = 1 + alpha;
    final b1 = (1 - math.cos(w)) / a0;
    return _Biquad._(b1 / 2, b1, -2 * math.cos(w) / a0, (1 - alpha) / a0);
  }

  /// The third feedforward coefficient equals the first.
  final double _b0, _b1, _a1, _a2;
  double _z1 = 0, _z2 = 0;

  void process(Float64List samples) {
    for (var i = 0; i < samples.length; i++) {
      final x = samples[i];
      final y = _b0 * x + _z1;
      _z1 = _b1 * x - _a1 * y + _z2;
      _z2 = _b0 * x - _a2 * y;
      samples[i] = y;
    }
  }
}

/// Finds a short burst of [frequency] in [samples]: the index where it is
/// loudest, or null if nothing stands out clearly.
int? findToneBurst(
  Float64List samples,
  double frequency,
  double sampleRate, {
  double minAboveMedianDb = 26,
}) {
  // Shift the frequency to 0 Hz and average over a few milliseconds, twice
  // for a smooth, centred envelope.
  final step = 2 * math.pi * frequency / sampleRate;
  var re = Float64List(samples.length), im = Float64List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    re[i] = samples[i] * math.cos(step * i);
    im[i] = samples[i] * math.sin(step * i);
  }
  final half = (0.003 * sampleRate).round();
  for (var pass = 0; pass < 2; pass++) {
    re = _movingAverage(re, half);
    im = _movingAverage(im, half);
  }
  if (re.length <= 8 * half) return null;
  // Skip the edges, where the averages see only part of the signal.
  final envelope = Float64List.fromList([
    for (var i = 2 * half; i < re.length - 2 * half; i++)
      re[i] * re[i] + im[i] * im[i],
  ]);
  var best = 0;
  for (var i = 1; i < envelope.length; i++) {
    if (envelope[i] > envelope[best]) best = i;
  }
  final sorted = Float64List.fromList(envelope)..sort();
  final median = sorted[sorted.length ~/ 2];
  final peak = envelope[best];
  if (peak < 1e-8 || energyToDb(peak) - energyToDb(median) < minAboveMedianDb) {
    return null;
  }
  return best + 2 * half;
}

/// Average of the [half] values on either side of each value.
Float64List _movingAverage(Float64List v, int half) {
  final out = Float64List(v.length);
  var sum = 0.0;
  for (var i = 0; i < v.length + half; i++) {
    if (i < v.length) sum += v[i];
    if (i > 2 * half) sum -= v[i - 2 * half - 1];
    if (i >= half) out[i - half] = sum / (2 * half + 1);
  }
  return out;
}
