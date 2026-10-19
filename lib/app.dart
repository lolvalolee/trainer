import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'data/repositories/key_vault_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'modules/app_module/cubits/splash/splash_cubit.dart';
import 'modules/core/auth_cubit.dart';
import 'modules/core/settings_cubit.dart';
import 'modules/core/user_socket_cubit.dart';
import 'resources/constants.dart';
import 'resources/theme/app_text_styles.dart';
import 'resources/theme/app_theme.dart';
import 'widgets/app_core/app_notice.dart';

/// Кореневий віджет: тема, мова, роутер.
///
/// `MaterialApp.router`, а не `MaterialApp`: маршрути веде Modular, і йому
/// потрібні власні `routerDelegate` та `routeInformationParser`.
///
/// `StatefulWidget`, бо на старті треба один раз запустити ініціалізацію
/// застосунку (токен, налаштування, ключі). Раніше це робив лише екран
/// заставки на маршруті `/`, тож при перезавантаженні сторінки (F5) одразу на
/// глибокому маршруті токен із диска не читався — і запити падали з «немає
/// токена доступу». Тепер ініціалізація не залежить від поточного маршруту.
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  /// Готовий застосунок до показу маршруту: токен, налаштування й ключі вже
  /// прочитані з диска. Поки `false` — роутер не будуємо, щоб екрани глибокого
  /// маршруту не пішли в API раніше за токен.
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // Запускаємо після першого кадру: на цей момент Modular уже зареєстрував
    // усі бини, тож `Modular.get` не кине.
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialise());
  }

  /// Одноразова ініціалізація застосунку: токен, налаштування, ключі.
  ///
  /// Раніше це робив лише екран заставки на маршруті `/`. При перезавантаженні
  /// сторінки (F5) одразу на глибокому маршруті (напр. `/habitsModule/list`)
  /// заставка не будувалась, токен із диска не читався — і будь-який запит
  /// падав із «немає токена доступу». Тепер ініціалізація не залежить від
  /// поточного маршруту.
  Future<void> _initialise() async {
    try {
      final splash = Modular.tryGet<SplashCubit>();
      if (splash != null) {
        await splash.initialise();
      } else {
        // Fallback: тягнемо залежності напряму. Вони експортовані з
        // `CoreModule`, тож доступні з кореня застосунку.
        await Modular.get<AuthCubit>().load();
        await Modular.get<SettingsRepository>().load();
        await Modular.get<KeyVaultRepository>().load();
      }
    } catch (_) {
      // Ініціалізація не вдалась (напр. проблеми зі сховищем) — усе одно
      // показуємо застосунок: екран входу зможе відпрацювати далі.
    }

    // Піднімаємо канал користувача: він сам підпишеться на сесію і відкриє
    // WebSocket `/ws/user/<id>/`, щойно зʼявиться залогінений профіль.
    _startUserSocket();

    if (mounted) setState(() => _ready = true);
  }

  /// Створює [UserSocketCubit], щоб він почав слідкувати за сесією.
  ///
  /// Сам кубіт нічого не рендерить — він лише тримає канал у відповідності до
  /// стану авторизації. Тут ми змушуємо його інстанціюватися на старті.
  void _startUserSocket() {
    try {
      Modular.get<UserSocketCubit>();
    } catch (_) {
      // Канал не критичний для роботи застосунку — мовчки продовжуємо.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Поки ініціалізація не завершилась — просто логотип і спіннер, без
    // роутера: так жоден екран не зробить запит без токена.
    if (!_ready) return const _BootSplash();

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

/// Мінімальна заставка на час ініціалізації, до побудови роутера.
///
/// Обгорнута у власний `MaterialApp` (без `router`): поза ним `Text` і
/// `CircularProgressIndicator` не мають ні теми, ні `Directionality`. Тема тут
/// взята як світла заглушка — вибір теми користувача ще не прочитаний.
class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(appName, style: AppTextStyles.title),
                SizedBox(height: 24),
                CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      );
}
