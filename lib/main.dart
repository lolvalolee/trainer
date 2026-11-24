import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'app.dart';
import 'modules/app_module/app_module.dart';

const String _translationsPath = 'assets/translations';

const Locale ukrainian = Locale('uk');
const Locale english = Locale('en');
const Locale russian = Locale('ru');

/// The entry point. Here — and only here — lives everything that must be up
/// before the first frame. There is no app logic: it starts with `AppModule`.
Future<void> main() async {
  // Required before any await in main: otherwise plugins (storage,
  // localisation) touch the platform while the channel is not ready yet.
  WidgetsFlutterBinding.ensureInitialized();
  // The timezone database for the `timezone` package: needed to work out the
  // offset of the profile zone (daylight saving transitions included).
  tz.initializeTimeZones();
  await EasyLocalization.ensureInitialized();

  runApp(
    // ModularApp switches on the router and the injector.
    ModularApp(
      module: AppModule(),
      child: EasyLocalization(
        supportedLocales: const [ukrainian, english, russian],
        fallbackLocale: english,
        // Fallback by key: a string added to en.json but not translated yet
        // shows the English text rather than the raw key.
        useFallbackTranslations: true,
        useOnlyLangCode: true,
        saveLocale: true,
        path: _translationsPath,
        child: const App(),
      ),
    ),
  );
}
