import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_starter/app.dart';
import 'package:flutter_starter/modules/app_module/app_module.dart';
import 'package:flutter_starter/utils/navigate_mixin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `currentRoutePath()` is the single source of "where we are". If it returns
/// an incomplete path, `App` starts redirecting to the login screen while
/// already on it.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('after start-up the path equals the login route', (tester) async {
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
