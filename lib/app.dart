import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'curriculum/curriculum_provider.dart';
import 'features/calibration/calibration_screen.dart';
import 'features/debug_tuner/tuner_screen.dart';
import 'features/home/home_screen.dart';
import 'features/lesson/lesson_screen.dart';
import 'features/lesson/result_screen.dart';
import 'features/practice/practice_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/setup/setup_screen.dart';
import 'l10n/app_localizations.dart';
import 'progress/progress.dart';
import 'theme.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final prefs = ref.read(sharedPreferencesProvider);
  // On first launch, ask about the instrument and then calibrate.
  final firstLaunch = !(prefs.getBool('onboarded') ?? false);
  if (firstLaunch) prefs.setBool('onboarded', true);
  return GoRouter(
    initialLocation: firstLaunch ? '/setup?first=1' : '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/lesson/:id',
        builder: (context, state) {
          final lesson = ref
              .read(curriculumProvider)
              .lessonById(state.pathParameters['id']!);
          if (lesson == null) return const HomeScreen();
          return LessonScreen(key: ValueKey(lesson.id), lesson: lesson);
        },
      ),
      GoRoute(
        path: '/result',
        builder: (context, state) =>
            ResultScreen(result: state.extra! as LessonResult),
      ),
      GoRoute(
        path: '/practice',
        builder: (context, state) => const PracticeScreen(),
      ),
      GoRoute(
        path: '/calibration',
        builder: (context, state) => const CalibrationScreen(),
      ),
      GoRoute(
        path: '/setup',
        builder: (context, state) =>
            SetupScreen(firstLaunch: state.uri.queryParameters['first'] == '1'),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(path: '/tuner', builder: (context, state) => const TunerScreen()),
    ],
  );
});

class OpenHandpanApp extends ConsumerWidget {
  const OpenHandpanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      routerConfig: ref.watch(routerProvider),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
    );
  }
}
