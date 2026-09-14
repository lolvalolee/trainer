import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_starter/app.dart';
import 'package:flutter_starter/modules/app_module/app_module.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Найцінніший тест у проєкті: піднімає застосунок цілком.
///
/// `flutter analyze` не бачить помилок звʼязування — забутий bind падає лише
/// в рантаймі, `BindNotFoundException`, вже на пристрої. Цей тест ловить це
/// за секунди й проходить увесь шлях: заставка → екран входу.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('застосунок стартує і доходить до екрана входу', (tester) async {
    await tester.pumpWidget(
      ModularApp(
        module: AppModule(),
        child: EasyLocalization(
          supportedLocales: const [Locale('uk'), Locale('en')],
          fallbackLocale: const Locale('en'),
          useFallbackTranslations: true,
          useOnlyLangCode: true,
          // Локаль тестового середовища — en-US. Фіксуємо явно, щоб тест не
          // залежав від того, якою мовою його запустили.
          startLocale: const Locale('uk'),
          path: 'assets/translations',
          child: const App(),
        ),
      ),
    );

    // pumpAndSettle прокручує таймери й анімації, поки дерево не заспокоїться:
    // заставка встигає доініціалізуватися й піти на екран входу (токена немає).
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // startLocale — uk, тож перевіряємо українські рядки з uk.json.
    expect(find.text('Вхід'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
  });
}

