/// Decides whether a detected onset is a real strike or something to ignore:
/// room noise, sympathetic ringing of other fields, or a second onset
/// detected in the bloom of a strike that was just played.
class StrikeGate {
  StrikeGate({
    required this.minLoudnessDb,
    this.shadowMs = 350,
    this.shadowDb = 12,
    this.belowPeakDb = 30,
    this.peakDecayDbPerSecond = 8,
  });

  /// Absolute minimum loudness of a strike.
  double minLoudnessDb;

  /// For this long after a strike, quieter onsets are probably its echo,
  /// bloom or sympathetic resonance...
  final int shadowMs;

  /// ...when they are this much quieter than it.
  final double shadowDb;

  /// Onsets this much quieter than the (slowly decaying) loudest recent
  /// strike are ignored. Ghost notes are typically 10–20 dB below accents.
  final double belowPeakDb;
  final double peakDecayDbPerSecond;

  int? _lastTimeUs;
  double _lastDb = -120;
  int? _peakTimeUs;
  double _peakDb = -120;

  double _peakAt(int timeUs) {
    if (_peakTimeUs == null) return -120;
    final seconds = (timeUs - _peakTimeUs!) / 1e6;
    return _peakDb - peakDecayDbPerSecond * seconds.clamp(0, double.infinity);
  }

  bool accept(int timeUs, double loudnessDb) {
    if (loudnessDb < minLoudnessDb) return false;
    final last = _lastTimeUs;
    if (last != null &&
        timeUs - last < shadowMs * 1000 &&
        loudnessDb < _lastDb - shadowDb) {
      return false;
    }
    final peak = _peakAt(timeUs);
    if (loudnessDb < peak - belowPeakDb) return false;
    _lastTimeUs = timeUs;
    _lastDb = loudnessDb;
    if (loudnessDb >= peak) {
      _peakDb = loudnessDb;
      _peakTimeUs = timeUs;
    }
    return true;
  }
}
