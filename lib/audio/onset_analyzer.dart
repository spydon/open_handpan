import 'dart:math' as math;
import 'dart:typed_data';

import 'dsp.dart';

/// The spectral content of a detected strike.
class OnsetAnalysis {
  const OnsetAnalysis({
    required this.sampleIndex,
    required this.feature,
    required this.transientFeature,
    required this.magnitudes,
    required this.windowLength,
    required this.loudnessDb,
    required this.decayDbPerSecond,
  });

  /// Absolute sample index (since the stream started) of the onset.
  final int sampleIndex;

  /// Normalised log-frequency feature of the energy added by the strike.
  final Float64List feature;

  /// Normalised log-frequency feature of the attack (short window), used to
  /// recognise percussive hits.
  final Float64List transientFeature;

  /// Linear magnitude spectrum of the energy added by the strike.
  final Float64List magnitudes;
  final int windowLength;

  /// Loudness of the energy added by the strike, in dBFS.
  final double loudnessDb;

  /// How fast the sound fades after the attack. Struck notes ring on and
  /// fade by a few dB per second; clicks and knocks (typing, a tapped table)
  /// fade by hundreds, even when they ring briefly at a pitch.
  final double decayDbPerSecond;
}

class OnsetConfig {
  const OnsetConfig({
    this.frameSize = 2048,
    this.hopSize = 512,
    this.minIntervalMs = 70,
    this.maskMs = 120,
    this.fluxLag = 2,
    this.thresholdFactor = 2.2,
    this.minFlux = 4.0,
    this.noiseFloorDb = -60,
    this.gateMarginDb = 8,
    this.windowLengths = const [8192, 4096, 2048],
  });

  final int frameSize;
  final int hopSize;
  final int minIntervalMs;

  /// For this long after an onset, new onsets need at least a third of its
  /// flux.
  final int maskMs;

  /// Compare each frame with the one this many hops earlier.
  final int fluxLag;

  /// The flux must be this many times the recent median flux.
  final double thresholdFactor;

  /// Absolute minimum spectral flux for an onset.
  final double minFlux;
  final double noiseFloorDb;

  /// The added energy must be this much above the noise floor.
  final double gateMarginDb;

  /// Candidate analysis window lengths, longest first.
  final List<int> windowLengths;

  OnsetConfig copyWith({double? noiseFloorDb}) => OnsetConfig(
    frameSize: frameSize,
    hopSize: hopSize,
    minIntervalMs: minIntervalMs,
    maskMs: maskMs,
    fluxLag: fluxLag,
    thresholdFactor: thresholdFactor,
    minFlux: minFlux,
    noiseFloorDb: noiseFloorDb ?? this.noiseFloorDb,
    gateMarginDb: gateMarginDb,
    windowLengths: windowLengths,
  );
}

/// Streaming onset detector (spectral flux) that analyses the spectrum of
/// each strike.
///
/// Handpan notes ring for a long time, so the spectrum after an onset also
/// contains the notes played before. To find what was *added* by the strike,
/// the spectrum of the window before the onset is subtracted from the
/// spectrum after the onset.
class OnsetAnalyzer {
  OnsetAnalyzer({required this.sampleRate, this.config = const OnsetConfig()})
    : _maxWindow = config.windowLengths.reduce(math.max);

  final double sampleRate;
  OnsetConfig config;
  final int _maxWindow;

  /// Rolling sample buffer. `_buffer[0]` is absolute sample `_bufferStart`.
  Float64List _buffer = Float64List(0);
  int _bufferLength = 0;
  int _bufferStart = 0;

  int get totalSamples => _bufferStart + _bufferLength;

  /// Absolute index of the start of the next frame to analyse.
  int _nextFrame = 0;

  /// The last [OnsetConfig.fluxLag] log frames, oldest first.
  final List<Float64List> _previousLogFrames = [];
  final List<double> _recentFlux = [];
  double _lastFlux = 0;
  // Far in the past (and representable on the web).
  int _lastOnset = -0x7fffffff;
  double _lastOnsetFlux = 0;
  final List<int> _pending = [];

  /// Latest frame level in dBFS, for level meters.
  double currentLevelDb = -120;

  /// Feeds new samples and returns the analyses of onsets that could be
  /// completed with the data received so far.
  List<OnsetAnalysis> addSamples(Float64List samples) {
    _append(samples);
    final results = <OnsetAnalysis>[];
    while (_nextFrame + config.frameSize <= totalSamples) {
      _processFrame(_nextFrame, results);
      _nextFrame += config.hopSize;
    }
    _finalizePending(results, force: false);
    _trim();
    return results;
  }

  /// Analyses pending onsets with whatever data is available.
  List<OnsetAnalysis> flush() {
    final results = <OnsetAnalysis>[];
    _finalizePending(results, force: true);
    return results;
  }

  void _append(Float64List samples) {
    final needed = _bufferLength + samples.length;
    if (needed > _buffer.length) {
      final grown = Float64List(math.max(needed, _buffer.length * 2));
      grown.setRange(0, _bufferLength, _buffer);
      _buffer = grown;
    }
    _buffer.setRange(_bufferLength, needed, samples);
    _bufferLength = needed;
  }

  void _trim() {
    // Keep enough history for the pre-onset window of pending onsets.
    var keepFrom = _nextFrame - _maxWindow;
    for (final p in _pending) {
      keepFrom = math.min(keepFrom, p - _maxWindow);
    }
    final drop = keepFrom - _bufferStart;
    if (drop > _maxWindow * 4) {
      _buffer.setRange(0, _bufferLength - drop, _buffer, drop);
      _bufferLength -= drop;
      _bufferStart += drop;
    }
  }

  /// Copies [length] samples starting at absolute index [start], zero padded
  /// outside the available range.
  Float64List _slice(int start, int length) {
    final out = Float64List(length);
    for (var i = 0; i < length; i++) {
      final index = start + i - _bufferStart;
      if (index >= 0 && index < _bufferLength) out[i] = _buffer[index];
    }
    return out;
  }

  void _processFrame(int start, List<OnsetAnalysis> results) {
    final frame = _slice(start, config.frameSize);
    currentLevelDb = rmsDb(frame);
    final mags = magnitudeSpectrum(frame);
    final binWidth = sampleRate / config.frameSize;
    final lo = (80 / binWidth).floor();
    final hi = math.min(mags.length - 1, (5000 / binWidth).ceil());
    final logFrame = Float64List(hi - lo + 1);
    for (var k = lo; k <= hi; k++) {
      logFrame[k - lo] = math.log(1 + 1000 * mags[k]);
    }
    _previousLogFrames.add(logFrame);
    if (_previousLogFrames.length <= config.fluxLag) return;
    final previous = _previousLogFrames.removeAt(0);

    // SuperFlux-style: compare against the max of neighbouring bins of the
    // previous frame, which suppresses flux from beating and slight
    // frequency changes of ringing notes.
    var flux = 0.0;
    for (var i = 0; i < logFrame.length; i++) {
      var p = previous[i];
      if (i > 0 && previous[i - 1] > p) p = previous[i - 1];
      if (i + 1 < previous.length && previous[i + 1] > p) p = previous[i + 1];
      final d = logFrame[i] - p;
      if (d > 0) flux += d;
    }

    final sorted = [..._recentFlux]..sort();
    final median = sorted.isEmpty ? 0.0 : sorted[sorted.length ~/ 2];
    // Mask small flux bumps right after a strong onset.
    // The flux first crosses the threshold when the attack reaches the
    // second half of the (Hann windowed) frame.
    final onset = start + config.frameSize * 3 ~/ 4;
    final sinceOnsetMs = (onset - _lastOnset) * 1000 / sampleRate;
    final mask = sinceOnsetMs < config.maskMs ? _lastOnsetFlux * 0.35 : 0.0;
    final threshold = math.max(
      math.max(config.minFlux, median * config.thresholdFactor),
      mask,
    );
    final rising = flux > threshold && _lastFlux <= threshold;
    _lastFlux = flux;
    if (sinceOnsetMs < config.maskMs && flux > _lastOnsetFlux) {
      _lastOnsetFlux = flux;
    }
    _recentFlux.add(flux);
    if (_recentFlux.length > 40) _recentFlux.removeAt(0);

    final minInterval = config.minIntervalMs * sampleRate / 1000;
    if (rising && onset - _lastOnset >= minInterval) {
      _lastOnset = onset;
      _lastOnsetFlux = flux;
      // A new onset finalises the previous pending one with a short window.
      _finalizePending(results, force: false, nextOnset: onset);
      _pending.add(onset);
    }
  }

  int get _attackSkip => (0.005 * sampleRate).round();

  void _finalizePending(
    List<OnsetAnalysis> results, {
    required bool force,
    int? nextOnset,
  }) {
    while (_pending.isNotEmpty) {
      final onset = _pending.first;
      final start = onset + _attackSkip;
      final limit = nextOnset ?? totalSamples;
      final available = limit - start;
      int? window;
      if (available >= _maxWindow) {
        window = _maxWindow;
      } else if (nextOnset != null || force) {
        window = config.windowLengths.firstWhere(
          (w) => w <= available,
          orElse: () => config.windowLengths.last,
        );
      }
      if (window == null) return;
      _pending.removeAt(0);
      final analysis = _analyse(onset, start, window);
      if (analysis != null) results.add(analysis);
    }
  }

  /// Positive spectral difference between the window starting at [postStart]
  /// and the window ending at [preEnd].
  Float64List _addedSpectrum(int preEnd, int postStart, int length) {
    final postMags = magnitudeSpectrum(_slice(postStart, length));
    final preMags = magnitudeSpectrum(_slice(preEnd - length, length));
    final added = Float64List(postMags.length);
    for (var k = 0; k < added.length; k++) {
      final d = postMags[k] - preMags[k];
      added[k] = d > 0 ? d : 0;
    }
    return added;
  }

  OnsetAnalysis? _analyse(int onset, int start, int window) {
    // Long window after the attack: pitch content of the strike.
    final added = _addedSpectrum(onset, start, window);

    // Short window with the onset in its first quarter (where a Hann window
    // already has weight): the attack itself, for loudness and taks.
    const shortLength = 2048;
    final shortStart = onset - shortLength ~/ 4;
    final transient = _addedSpectrum(shortStart, shortStart, shortLength);

    // A Hann-windowed sine of amplitude A has a summed squared magnitude of
    // ~1.5 A², so this is roughly the amplitude of the strike in dBFS.
    var energy = 0.0;
    for (final m in transient) {
      energy += m * m;
    }
    final loudness = energyToDb(energy / 1.5);
    if (loudness < config.noiseFloorDb + config.gateMarginDb) return null;

    // Compare the level just after the attack with the end of the window.
    final block = (0.01 * sampleRate).round();
    final early = start + block;
    final late = start + window - block;
    final decay = late > early
        ? (rmsDb(_slice(early, block)) - rmsDb(_slice(late, block))) /
              ((late - early) / sampleRate)
        : 0.0;

    return OnsetAnalysis(
      sampleIndex: onset,
      feature: normalizeFeature(logSpectrum(added, window, sampleRate)),
      transientFeature: normalizeFeature(
        logSpectrum(transient, shortLength, sampleRate),
      ),
      magnitudes: added,
      windowLength: window,
      loudnessDb: loudness,
      decayDbPerSecond: decay,
    );
  }
}
