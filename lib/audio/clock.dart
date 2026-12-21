/// Monotonic app clock shared by audio input, playback and lessons.
final Stopwatch _clock = Stopwatch()..start();

/// Microseconds since app start.
int nowUs() => _clock.elapsedMicroseconds;
