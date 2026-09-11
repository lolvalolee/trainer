import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'modules/core/settings_cubit.dart';
import 'resources/constants.dart';
import 'resources/theme/app_theme.dart';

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

    return BlocBuilder<SettingsCubit, SettingsState>(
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
      ),
    );
  }
}
