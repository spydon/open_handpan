import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_handpan/widgets/motion.dart';

void main() {
  late double value;

  Future<void> pump(
    WidgetTester tester, {
    bool active = true,
    Object? trigger,
    bool reduced = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Pulsating(
        active: active,
        trigger: trigger,
        builder: (context, v) {
          value = v;
          return const SizedBox();
        },
      ),
    ),
  );

  testWidgets('swings between 1 and 0 while active', (tester) async {
    await pump(tester);
    expect(value, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(value, closeTo(0, 0.01));
    await tester.pump(const Duration(milliseconds: 500));
    expect(value, closeTo(1, 0.01));

    await pump(tester, active: false);
    expect(value, 0);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('starts over when the trigger changes', (tester) async {
    await pump(tester, trigger: 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(value, closeTo(0, 0.01));
    await pump(tester, trigger: 2);
    expect(value, 1);
  });

  testWidgets('stays at 1 when motion is reduced', (tester) async {
    await pump(tester, reduced: true);
    expect(value, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
