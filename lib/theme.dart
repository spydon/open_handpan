import 'package:material_ui/material_ui.dart';

import 'widgets/motion.dart';

/// Calm, meditative palette: sand, sage and deep teal, with warm gold for
/// stars.
abstract final class AppColors {
  static const teal = Color(0xFF3E7C7A);
  static const sage = Color(0xFF8FB3A5);
  static const sand = Color(0xFFF3EEE4);
  static const mist = Color(0xFFE2ECE8);
  static const night = Color(0xFF13202A);
  static const deepSea = Color(0xFF1C3038);
  static const gold = Color(0xFFD9A441);
  static const correct = Color(0xFF5FA37E);
  static const wrong = Color(0xFFC9736A);
  static const unsure = Color(0xFFE3C35A);
  static const target = Color(0xFF6FB7C9);

  /// What [target] pulsates to on the dark shell of the handpan diagram.
  static const targetBright = Color(0xFFDDF8FF);
  static const steel = Color(0xFF4A5560);
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.teal,
    brightness: brightness,
  );
  final dark = brightness == Brightness.dark;
  final buttonText = ThemeData(brightness: brightness).textTheme.labelLarge
      ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
  return ThemeData(
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const CalmPageTransitionsBuilder(),
      },
    ),
    colorScheme: scheme,
    brightness: brightness,
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: dark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.white.withValues(alpha: 0.7),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}

/// Soft gradient background used behind every screen.
class CalmBackground extends StatelessWidget {
  const CalmBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [AppColors.night, AppColors.deepSea]
              : const [AppColors.sand, AppColors.mist],
        ),
      ),
      child: child,
    );
  }
}
