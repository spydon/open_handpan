import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/audio/strike_gate.dart';

void main() {
  int ms(int v) => v * 1000;

  test('rejects sounds below the absolute minimum', () {
    final gate = StrikeGate(minLoudnessDb: -45);
    expect(gate.accept(ms(0), -50), isFalse);
    expect(gate.accept(ms(0), -30), isTrue);
  });

  test('rejects quiet onsets right after a strike', () {
    final gate = StrikeGate(minLoudnessDb: -60);
    expect(gate.accept(ms(0), -15), isTrue);
    // Bloom or sympathetic ringing 100 ms later, 20 dB quieter.
    expect(gate.accept(ms(100), -35), isFalse);
    // A real (similarly loud) strike right after is fine.
    expect(gate.accept(ms(150), -18), isTrue);
    // A quiet ghost note later on is fine too.
    expect(gate.accept(ms(700), -32), isTrue);
    // A ghost note an eighth after a tak at 88 bpm still counts.
    expect(gate.accept(ms(1000), -15), isTrue);
    expect(gate.accept(ms(1341), -28), isTrue);
  });

  test('rejects onsets far below recent strikes', () {
    final gate = StrikeGate(minLoudnessDb: -70);
    expect(gate.accept(ms(0), -10), isTrue);
    expect(gate.accept(ms(1000), -50), isFalse);
    // The reference decays, so after a while quiet playing counts again.
    expect(gate.accept(ms(6000), -50), isTrue);
  });
}
