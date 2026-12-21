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

/// Set once the player has finished the first-launch setup.
const onboardedKey = 'onboarded';

final routerProvider = Provider<GoRouter>((ref) {
  final prefs = ref.read(sharedPreferencesProvider);
  // On first launch, ask about the instrument and then calibrate. The setup
  // screen marks onboarding as done.
  final firstLaunch = !(prefs.getBool(onboardedKey) ?? false);
  return GoRouter(
    initialLocation: firstLaunch ? '/setup?first=1' : '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/lesson/:id',
        // Unknown and locked lessons (e.g. typed into the address bar on the
        // web) lead home.
        redirect: (context, state) {
          final lesson = ref
              .read(curriculumProvider)
              .lessonById(state.pathParameters['id']!);
          if (lesson == null) return '/';
          return ref.read(unlockRulesProvider).canPlay(lesson) ? null : '/';
        },
        builder: (context, state) {
          final lesson = ref
              .read(curriculumProvider)
              .lessonById(state.pathParameters['id']!)!;
          return LessonScreen(key: ValueKey(lesson.id), lesson: lesson);
        },
      ),
      GoRoute(
        path: '/result',
        // The result is passed in memory; it is gone after a page reload.
        redirect: (context, state) => state.extra is LessonResult ? null : '/',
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
  const OpenHandpanApp({this.theme = buildTheme, super.key});

  /// Builds the light and dark themes (replaceable for screenshots).
  final ThemeData Function(Brightness) theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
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
