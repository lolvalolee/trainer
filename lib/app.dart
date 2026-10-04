import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'modules/core/auth_cubit.dart';
import 'modules/core/settings_cubit.dart';
import 'resources/constants.dart';
import 'resources/theme/app_theme.dart';
import 'widgets/app_core/app_notice.dart';

/// Кореневий віджет: тема, мова, роутер.
///
/// `MaterialApp.router`, а не `MaterialApp`: маршрути веде Modular, і йому
/// потрібні власні `routerDelegate` та `routeInformationParser`.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    // BlocBuilder саме тут, навколо MaterialApp: перемикач теми має
    // перемальовувати весь застосунок, а не один екран.
    final settings = Modular.get<SettingsCubit>();
    final auth = Modular.get<AuthCubit>();

    return BlocListener<AuthCubit, AuthState>(
      bloc: auth,
      // Мова з профілю — це побічний ефект (змінює локаль), тому listener,
      // а не builder: перемальовувати дерево на кожен стан не треба.
      listener: (context, state) => _applyProfileLanguage(context, state),
      child: BlocBuilder<SettingsCubit, SettingsState>(
        bloc: settings,
        builder: (context, state) => MaterialApp.router(
          title: appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: state.settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          routeInformationParser: Modular.routeInformationParser,
          routerDelegate: Modular.routerDelegate,
          // Хост сповіщень стоїть над усіма екранами: короткі алерти
          // (напр. «тренування створено») видно незалежно від навігації.
          builder: (context, child) =>
              AppNoticeHost(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }

  /// Ставить локаль за мовою з профілю (`user.language`, напр. `"ru"`).
  ///
  /// Застосовуємо лише коли мова підтримується й відрізняється від поточної —
  /// інакше `setLocale` спрацьовував би на кожен стан і затирав ручний вибір
  /// мови із налаштувань.
  void _applyProfileLanguage(BuildContext context, AuthState state) {
    final code = state.user?.language;
    if (code == null || code.isEmpty) return;

    final supported =
        context.supportedLocales.any((l) => l.languageCode == code);
    if (!supported) return;
    if (context.locale.languageCode == code) return;

    context.setLocale(Locale(code));
  }
}
