import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'data/repositories/key_vault_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/version_repository.dart';
import 'modules/app_module/cubits/splash/splash_cubit.dart';
import 'modules/core/auth_cubit.dart';
import 'modules/core/settings_cubit.dart';
import 'modules/core/user_socket_cubit.dart';
import 'modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import 'modules/login_module/login_routes_config.dart';
import 'resources/constants.dart';
import 'resources/theme/app_text_styles.dart';
import 'resources/theme/app_theme.dart';
import 'utils/navigate_mixin.dart';
import 'widgets/app_core/app_notice.dart';
import 'widgets/app_core/version_mismatch_notice.dart';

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

  /// Показувати смугу попередження про розбіжність версій.
  ///
  /// `false` також коли бекенд не відповів: «невідомо» — це не «не збігається»,
  /// і лякати користувача через недоступний ендпоінт версії не можна.
  bool _versionMismatch = false;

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

    // Список ключів шифрування — один раз на старті: його читають
    // `EncryptedTextField`, форма ключа й іконка замка в панелі. Помилку
    // ковтаємо: без ключів працює все, крім шифрованих полів, а вони
    // перезапитають список самі при відкритті.
    await _loadEncryptionKeys();

    // Версія бекенду — паралельно з каналом: вона не потрібна для входу, і
    // роутер не повинен чекати на неї.
    _checkVersions();

    // Піднімаємо канал користувача: він сам підпишеться на сесію і відкриє
    // WebSocket `/ws/user/<id>/`, щойно зʼявиться залогінений профіль.
    _startUserSocket();

    if (mounted) setState(() => _ready = true);
  }

  /// Вантажить список ключів шифрування (id, назва, контрольна фраза).
  ///
  /// Тільки для залогінених: без сесії запит гарантовано дасть 401 і
  /// викине зайвий сигнал «сесія істекла» на екрані входу.
  Future<void> _loadEncryptionKeys() async {
    try {
      final auth = Modular.tryGet<AuthCubit>();
      final keys = Modular.tryGet<EncryptionKeysCubit>();
      if (auth == null || keys == null) return;
      if (!auth.state.isLoggedIn) return;
      await keys.load();
    } catch (_) {
      // Ключі — не привід ламати старт. Поле шифрування довантажить їх саме.
    }
  }

  /// Тягне версію бекенду й вирішує, чи показувати попередження.
  ///
  /// Помилку ковтаємо навмисно: недоступний `/api/version/` (старий бекенд,
  /// обірваний звʼязок) — не привід ламати старт застосунку.
  Future<void> _checkVersions() async {
    final versions = Modular.tryGet<VersionRepository>();
    if (versions == null) return;

    try {
      await versions.load();
    } catch (_) {
      return;
    }

    if (!mounted || !versions.isMismatch) return;

    // Про цю саму пару версій уже попереджали — не повторюємо на кожному
    // запуску. Користувач бачив повідомлення, рішення за ним.
    final alreadyShown = await versions.wasMismatchShown();
    if (alreadyShown || !mounted) return;

    await versions.markMismatchShown();
    if (!mounted) return;
    setState(() => _versionMismatch = true);
  }

  /// Ховає смугу попередження. Пам'ять про показане вже стоїть — повторно
  /// на цьому запуску вона не з'явиться.
  void _dismissVersionMismatch() => setState(() => _versionMismatch = false);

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
    final versions = Modular.get<VersionRepository>();

    return BlocListener<AuthCubit, AuthState>(
      bloc: auth,
      // Два побічні ефекти: мова з профілю (listener, а не builder — дерево
      // немає перемальовуватись) і вихід на екран входу, коли сесія скінчилась.
      listener: (context, state) {
        _applyProfileLanguage(context, state);
        _leaveToLoginOnSignOut(state);
      },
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
          builder: (context, child) => AppNoticeHost(
            child: _WithVersionBanner(
              show: _versionMismatch,
              appVersion: versions.appVersion,
              backendVersion: versions.backendVersion ?? '',
              onDismiss: _dismissVersionMismatch,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }

  /// Уводит с любого экрана, когда сессия закончилась.
  ///
  /// Две разные причины — два разных адреса:
  /// - сервер не принял токен (`AuthCubit.sessionExpired`) → **отдельный
  ///   экран** «сессия истекла»: человек должен увидеть, что случилось;
  /// - пользователь вышел сам → сразу форма входа, объяснять нечего.
  ///
  /// Решение принимается **здесь**, а не на экранах: отказ по токену касается
  /// всего приложения сразу, и каждый экран не должен про него знать.
  void _leaveToLoginOnSignOut(AuthState state) {
    final session = state.session;
    final loggedIn = session.access != null && session.access!.isNotEmpty;
    // Пока сессия жива — никуда не уводим. Смена «пользователь → null» при
    // выходе тоже подходит: токенов больше нет.
    if (loggedIn) return;

    final loginPath = LoginRoute().path();
    final expiredPath = SessionExpiredRoute().path();

    // Условие собрано из обоих адресов: с экрана «сессия истекла» повторно
    // туда же не переходим, со входа — не уходим на вход. `null` (роутер ещё
    // не построил стек) не совпадает ни с чем — уводим, как положено.
    final current = currentRoutePath();
    if (current == loginPath || current == expiredPath) return;

    final target = Modular.get<AuthCubit>().sessionExpired
        ? expiredPath
        : loginPath;

    // `false` — чтобы «назад» не вернул на экран с уже недействительным
    // токеном.
    Modular.to.pushNamedAndRemoveUntil(target, (_) => false);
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

/// Смуга розбіжності версій над усім деревом екранів.
///
/// Окремий віджет, а не `Column` прямо в `builder`: коли попередження немає,
/// дерево маршруту не обгортається зайвим `Column` і не втрачає розтягнення
/// по висоті.
class _WithVersionBanner extends StatelessWidget {
  const _WithVersionBanner({
    required this.show,
    required this.appVersion,
    required this.backendVersion,
    required this.onDismiss,
    required this.child,
  });

  final bool show;
  final String appVersion;
  final String backendVersion;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!show) return child;

    return Column(
      children: [
        VersionMismatchNotice(
          appVersion: appVersion,
          backendVersion: backendVersion,
          onDismiss: onDismiss,
        ),
        Expanded(child: child),
      ],
    );
  }
}
