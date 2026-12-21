// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the Google Play phone screenshots (1080x1920) off-screen.
//
//   flutter test screenshots/
//
// Images are written to screenshots/images/. Fonts are loaded from the
// Flutter SDK (Roboto, Material icons) and the system (DejaVu Sans for ♭,
// Noto Color Emoji), since tests otherwise draw boxes instead of text.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_handpan/app.dart';
import 'package:open_handpan/audio/note_input.dart';
import 'package:open_handpan/calibration/calibration_profile.dart';
import 'package:open_handpan/curriculum/curriculum_provider.dart';
import 'package:open_handpan/features/lesson/result_screen.dart';
import 'package:open_handpan/progress/progress.dart';
import 'package:open_handpan/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _size = Size(1080, 1920);
const _pixelRatio = 2.625;
final _today = DateTime(2026, 12, 22, 18);

final _flutterRoot = File(Platform.resolvedExecutable)
    .parent
    .parent
    .parent
    .parent
    .parent
    .parent
    .path;

/// A copy of a TrueType font that claims a different weight (the test font
/// collection only matches exact weights, and Roboto has no 600).
Uint8List _withWeight(Uint8List font, int weight) {
  final copy = Uint8List.fromList(font);
  final data = ByteData.sublistView(copy);
  final tables = data.getUint16(4);
  for (var i = 0; i < tables; i++) {
    final record = 12 + i * 16;
    final tag = String.fromCharCodes(copy.sublist(record, record + 4));
    if (tag == 'OS/2') {
      data.setUint16(data.getUint32(record + 8) + 4, weight);
    }
  }
  return copy;
}

Future<void> _loadFonts() async {
  Future<void> load(
    String family,
    List<String> paths, {
    List<Uint8List> extra = const [],
  }) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
      );
    }
    for (final font in extra) {
      loader.addFont(Future.value(ByteData.sublistView(font)));
    }
    await loader.load();
  }

  final material = '$_flutterRoot/bin/cache/artifacts/material_fonts';
  final roboto = [
    for (final w in ['Light', 'Regular', 'Medium', 'Bold'])
      '$material/Roboto-$w.ttf',
  ];
  final semiBold = _withWeight(
    File('$material/Roboto-Medium.ttf').readAsBytesSync(),
    600,
  );
  await load('Roboto', roboto, extra: [semiBold]);
  await load('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  await load('Bravura', ['assets/fonts/Bravura.otf']);
  await load('DejaVu Sans', [
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]);
  await load('Noto Color Emoji', [
    '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',
  ]);
}

ThemeData _theme(Brightness brightness) {
  final theme = buildTheme(brightness);
  const fallback = ['DejaVu Sans', 'Noto Color Emoji'];
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamilyFallback: fallback),
    primaryTextTheme: theme.primaryTextTheme.apply(
      fontFamilyFallback: fallback,
    ),
  );
}

/// Stars for every lesson before [nextLessonId].
Map<String, int> _starsUntil(ProviderContainer c, String nextLessonId) {
  final stars = <String, int>{};
  var i = 0;
  for (final lesson in c.read(curriculumProvider).lessons) {
    if (lesson.id == nextLessonId) break;
    stars[lesson.id] = i++ % 4 == 2 ? 2 : 3;
  }
  return stars;
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  String nextLessonId = 'a1.l1',
}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = _pixelRatio;
  tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  SharedPreferences.setMockInitialValues({'onboarded': true});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => _today),
    ],
  );
  addTearDown(container.dispose);
  final stars = _starsUntil(container, nextLessonId);
  await prefs.setString(
    'progress.d_kurd_10',
    jsonEncode({'stars': stars, 'streak': {}, 'stats': {}}),
  );
  await prefs.setString(
    'streak',
    jsonEncode({'lastDay': '2026-12-22', 'current': 12, 'longest': 21}),
  );
  container.invalidate(progressProvider);
  await container
      .read(calibrationProvider.notifier)
      .save(
        CalibrationProfile(
          scaleId: 'd_kurd_10',
          centsOffsets: List.filled(10, 0),
          templates: List.filled(10, null),
          templateWindow: 8192,
          sampleRate: 44100,
        ),
      );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const OpenHandpanApp(theme: _theme),
    ),
  );
  await _settle(tester);
  return container;
}

Future<void> _settle(WidgetTester tester, {int frames = 10}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pretends the microphone is on and hears a little sound.
void _micOn(ProviderContainer container) {
  final input = container.read(noteInputProvider);
  input.state.value = MicState.listening;
  input.level.value = -38;
}

Future<void> _shoot(WidgetTester tester, String name) async {
  // Images decode asynchronously, which fake test time never gets to.
  for (final element in find.byType(Image).evaluate()) {
    await tester.runAsync(
      () => precacheImage((element.widget as Image).image, element),
    );
  }
  await tester.pump();
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  // The root layer is already in physical pixels.
  final image = await tester.runAsync(() => layer.toImage(Offset.zero & _size));
  final bytes = await tester.runAsync(
    () => image!.toByteData(format: ui.ImageByteFormat.png),
  );
  final file = File('screenshots/images/$name.png')
    ..parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('1 home', (tester) async {
    await _pumpApp(tester, nextLessonId: 'a1.l4');
    // Show the top bar (streak, stars) rather than centring the next lesson.
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await _settle(tester, frames: 2);
    await _shoot(tester, '1_home');
  });

  testWidgets('2 sequence', (tester) async {
    final c = await _pumpApp(tester, nextLessonId: 'a2.l4');
    c.read(routerProvider).go('/lesson/a2.l4');
    await _settle(tester);
    _micOn(c);
    final input = c.read(noteInputProvider);
    for (final note in [2, 4]) {
      input.simulate(note);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await _settle(tester, frames: 3);
    _micOn(c);
    await _shoot(tester, '2_sequence');
  });

  testWidgets('3 rhythm', (tester) async {
    final c = await _pumpApp(tester, nextLessonId: 'b1.l2');
    c.read(routerProvider).go('/lesson/b1.l2');
    await _settle(tester);
    _micOn(c);
    // The rhythm starts by itself; the session runs on the real clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2600)),
    );
    await tester.pump(const Duration(milliseconds: 2600));
    final input = c.read(noteInputProvider);
    // Count-in (4 beats at 60 bpm, plus half a beat), then play along on
    // the beat, scheduled against the real clock.
    final clock = Stopwatch()..start();
    Future<void> until(int ms) => tester.runAsync(
      () => Future<void>.delayed(
        Duration(milliseconds: (ms - clock.elapsedMilliseconds).clamp(0, ms)),
      ),
    );
    const notes = [0, 3, 0, 5, 0];
    for (final (i, note) in notes.indexed) {
      await until(4500 + i * 1000);
      input.simulate(note);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await until(4500 + (notes.length - 1) * 1000 + 450);
    _micOn(c);
    await tester.pump(const Duration(milliseconds: 16));
    await _shoot(tester, '3_rhythm');
  });

  testWidgets('4 result', (tester) async {
    final c = await _pumpApp(tester, nextLessonId: 'a2.l4');
    final lesson = c.read(curriculumProvider).lessonById('a2.l4')!;
    c
        .read(routerProvider)
        .go(
          '/result',
          extra: LessonResult(lesson: lesson, stars: 3, accuracy: 1),
        );
    await _settle(tester, frames: 30);
    await _shoot(tester, '4_result');
  });

  testWidgets('5 song path', (tester) async {
    await _pumpApp(tester, nextLessonId: 'a.song.p3');
    await tester.scrollUntilVisible(
      find.textContaining('Hot Cross Buns'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 120));
    await _settle(tester);
    await _shoot(tester, '5_song');
  });

  testWidgets('6 setup', (tester) async {
    final c = await _pumpApp(tester);
    c.read(routerProvider).go('/setup');
    await _settle(tester);
    await _shoot(tester, '6_setup');
  });
}
