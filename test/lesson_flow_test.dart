import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_handpan/app.dart';
import 'package:open_handpan/audio/note_input.dart';
import 'package:open_handpan/curriculum/curriculum_provider.dart';
import 'package:open_handpan/curriculum/models.dart';
import 'package:open_handpan/instrument/instrument_setup.dart';
import 'package:open_handpan/instrument/scales/d_kurd.dart';
import 'package:open_handpan/progress/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The home screen has a never-ending pulse animation, so pumpAndSettle
/// cannot be used.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  bool onboarded = true,
}) async {
  SharedPreferences.setMockInitialValues({'onboarded': onboarded});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const OpenHandpanApp(),
    ),
  );
  await settle(tester);
  return container;
}

/// Plays every exercise of a lesson of ordered notes through simulated input.
Future<void> playLesson(
  WidgetTester tester,
  ProviderContainer container,
  Lesson lesson, {
  Set<int> missExercises = const {},
}) async {
  final input = container.read(noteInputProvider);
  for (final (i, exercise) in lesson.exercises.indexed) {
    final notes = switch (exercise) {
      FindNote(:final note) => [note],
      PlaySequence(:final notes) => notes,
      _ => throw UnsupportedError('Only ordered exercises'),
    };
    for (final note in notes) {
      if (missExercises.contains(i)) {
        input.simulate((note + 1) % 10);
        await tester.pump(const Duration(milliseconds: 50));
      }
      input.simulate(note);
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Auto-advance to the next exercise.
    await tester.pump(const Duration(seconds: 2));
  }
  await settle(tester);
}

void main() {
  testWidgets('first launch asks about the handpan, then calibrates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);
    final container = await pumpApp(tester, onboarded: false);
    expect(find.text('Your handpan'), findsOneWidget);
    await tester.tap(find.text('9 notes'));
    await tester.tap(find.text('Two notes towards you'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Continue'), 200);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(container.read(instrumentSetupProvider).noteCount, 9);
    expect(
      container.read(instrumentSetupProvider).orientation,
      HandpanOrientation.pairTowardsYou,
    );
    expect(container.read(curriculumProvider).scaleId, 'd_kurd_9');
    expect(find.text('Begin'), findsOneWidget);
  });

  testWidgets('home shows the path with the first lesson', (tester) async {
    await pumpApp(tester);
    expect(find.text('Foundations'), findsOneWidget);
    expect(find.text('Meet your handpan'), findsOneWidget);
  });

  testWidgets('a perfect lesson gives 3 stars and unlocks the next', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    final lesson = container.read(curriculumProvider).lessonById('a1.l1')!;
    container.read(routerProvider).go('/lesson/a1.l1');
    await settle(tester);
    expect(find.text('Strike the ding, the centre note'), findsOneWidget);

    await playLesson(tester, container, lesson);

    expect(find.text('Lesson complete'), findsOneWidget);
    expect(find.text('100% accuracy'), findsOneWidget);
    expect(container.read(progressProvider).stars['a1.l1'], 3);
    expect(container.read(progressProvider).streak.current, 1);
  });

  testWidgets('one miss means fewer than 3 stars', (tester) async {
    final container = await pumpApp(tester);
    final curriculum = container.read(curriculumProvider);
    final lesson = curriculum.lessonById('a2.l1')!;
    // Finish the first section so the second one is unlocked.
    await container
        .read(progressProvider.notifier)
        .completeLesson(curriculum.sections.first.checkpoint.id, 3);
    container.read(routerProvider).go('/lesson/a2.l1');
    await settle(tester);

    await playLesson(tester, container, lesson, missExercises: {0});

    final stars = container.read(progressProvider).stars['a2.l1']!;
    expect(stars, lessThan(3));
    expect(stars, greaterThan(0));
    // Misses are remembered for the practice hub.
    expect(container.read(progressProvider).stats.notes, isNotEmpty);
  });

  testWidgets('locked lessons and stale results lead home', (tester) async {
    final container = await pumpApp(tester);
    final router = container.read(routerProvider);
    router.go('/lesson/e3.cp');
    await settle(tester);
    expect(find.text('Meet your handpan'), findsOneWidget);
    router.go('/result');
    await settle(tester);
    expect(find.text('Meet your handpan'), findsOneWidget);
  });
}
