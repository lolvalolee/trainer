import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_starter/app.dart';
import 'package:flutter_starter/modules/app_module/app_module.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The most valuable test in the project: it brings the whole app up.
///
/// `flutter analyze` does not see wiring errors — a forgotten bind fails only
/// at runtime, with `BindNotFoundException`, already on the device. This test
/// catches that in seconds and walks the whole path: splash → login screen.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('the app starts and reaches the login screen', (tester) async {
    await tester.pumpWidget(
      ModularApp(
        module: AppModule(),
        child: EasyLocalization(
          supportedLocales: const [Locale('uk'), Locale('en')],
          fallbackLocale: const Locale('en'),
          useFallbackTranslations: true,
          useOnlyLangCode: true,
          // The test environment's locale is en-US. Fixed explicitly so the
          // test does not depend on the language it was launched in.
          startLocale: const Locale('uk'),
          path: 'assets/translations',
          child: const App(),
        ),
      ),
    );

    // pumpAndSettle runs timers and animations until the tree settles: the
    // splash gets to finish initialising and go to the login screen (there is
    // no token).
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // startLocale is uk, so the Ukrainian strings from uk.json are checked.
    expect(find.text('Вхід'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
  });
}
