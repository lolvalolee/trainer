import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_starter/app.dart';
import 'package:flutter_starter/modules/app_module/app_module.dart';
import 'package:flutter_starter/utils/navigate_mixin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `currentRoutePath()` — единый источник «где мы». Если он вернёт не полный
/// путь, `App` начнёт уводить на экран входа, находясь уже на нём.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('после старта путь равен маршруту входа', (tester) async {
    await tester.pumpWidget(
      ModularApp(
        module: AppModule(),
        child: EasyLocalization(
          supportedLocales: const [Locale('uk'), Locale('en')],
          fallbackLocale: const Locale('en'),
          useFallbackTranslations: true,
          useOnlyLangCode: true,
          startLocale: const Locale('uk'),
          path: 'assets/translations',
          child: const App(),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(currentRoutePath(), '/loginModule/login');
  });
}
