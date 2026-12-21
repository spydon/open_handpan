import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app.dart';
import 'progress/progress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final bravura = await rootBundle.loadString('assets/fonts/Bravura-OFL.txt');
    yield LicenseEntryWithLineBreaks(['Bravura'], bravura);
  });
  // Keep the screen on while practising: the hands are on the handpan, not
  // on the phone.
  WakelockPlus.enable().ignore();
  // Browsers drop the wake lock when the tab is hidden; take it again.
  AppLifecycleListener(onResume: () => WakelockPlus.enable().ignore());
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const OpenHandpanApp(),
    ),
  );
}
