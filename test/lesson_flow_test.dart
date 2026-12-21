import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_handpan/app.dart';
import 'package:open_handpan/audio/note_input.dart';
import 'package:open_handpan/curriculum/curriculum_provider.dart';
import 'package:open_handpan/curriculum/models.dart';
import 'package:open_handpan/progress/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The home screen has a never-ending pulse animation, so pumpAndSettle
/// cannot be used.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'onboarded': true});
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
    final lesson = container.read(curriculumProvider).lessonById('a2.l1')!;
    container.read(routerProvider).go('/lesson/a2.l1');
    await settle(tester);

    await playLesson(tester, container, lesson, missExercises: {0});

    final stars = container.read(progressProvider).stars['a2.l1']!;
    expect(stars, lessThan(3));
    expect(stars, greaterThan(0));
    // Misses are remembered for the practice hub.
    expect(container.read(progressProvider).stats.notes, isNotEmpty);
  });
}
