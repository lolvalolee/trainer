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

/// Точка входу. Тут — і тільки тут — живе все, що треба підняти до першого
/// кадру. Логіки застосунку немає: вона починається з `AppModule`.
Future<void> main() async {
  // Обовʼязково перед будь-яким await у main: інакше плагіни (сховище,
  // локалізація) звертаються до платформи, поки канал ще не готовий.
  WidgetsFlutterBinding.ensureInitialized();
  // База таймзон для пакета `timezone`: потрібна, щоб рахувати офсет зони
  // профілю (з урахуванням переходів на літній час).
  tz.initializeTimeZones();
  await EasyLocalization.ensureInitialized();

  runApp(
    // ModularApp вмикає роутер і контейнер залежностей.
    ModularApp(
      module: AppModule(),
      child: EasyLocalization(
        supportedLocales: const [ukrainian, english, russian],
        fallbackLocale: english,
        // Підстановка по ключу: рядок, доданий в en.json і ще не перекладений,
        // покаже англійський текст, а не сирий ключ.
        useFallbackTranslations: true,
        useOnlyLangCode: true,
        saveLocale: true,
        path: _translationsPath,
        child: const App(),
      ),
    ),
  );
}
