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

/// Root widget: theme, locale, router.
///
/// `MaterialApp.router`, not `MaterialApp`: modular drives the routes and it
/// needs its own `routerDelegate` and `routeInformationParser`.
///
/// `StatefulWidget` because the app must be initialised once on start (token,
/// settings, keys). That used to happen only on the splash screen at route
/// `/`, so a page reload (F5) straight onto a deep route did not read the token
/// from disk — and requests failed with "no access token". Initialisation no
/// longer depends on the current route.
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  /// The app is ready to show a route: token, settings and keys are already
  /// read from disk. While `false` the router is not built, so screens of a
  /// deep route do not hit the API before the token is there.
  bool _ready = false;

  /// Show the version-mismatch banner.
  ///
  /// `false` also when the backend did not answer: "unknown" is not
  /// "mismatch", and an unavailable version endpoint must not alarm the user.
  bool _versionMismatch = false;

  @override
  void initState() {
    super.initState();
    // Run after the first frame: by then Modular has registered all binds, so
    // `Modular.get` will not throw.
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialise());
  }

  /// One-time app initialisation: token, settings, keys.
  ///
  /// That used to happen only on the splash screen at route `/`. On a page
  /// reload (F5) straight onto a deep route (e.g. `/habitsModule/list`) the
  /// splash was not built, the token was not read from disk — and every
  /// request failed with "no access token". Initialisation no longer depends
  /// on the current route.
  Future<void> _initialise() async {
    try {
      final splash = Modular.tryGet<SplashCubit>();
      if (splash != null) {
        await splash.initialise();
      } else {
        // Fallback: pull the dependencies directly. They are exported from
        // `CoreModule`, so they are reachable from the app root.
        await Modular.get<AuthCubit>().load();
        await Modular.get<SettingsRepository>().load();
        await Modular.get<KeyVaultRepository>().load();
      }
    } catch (_) {
      // Initialisation failed (e.g. storage problems) — show the app anyway:
      // the login screen can still work.
    }

    // The encryption key list — once on start: `EncryptedTextField`, the key
    // form and the lock icon read it. The error is swallowed: without keys
    // everything works except encrypted fields, and those re-request the list
    // themselves when opened.
    await _loadEncryptionKeys();

    // Backend version — in parallel with the socket: it is not needed for
    // login and the router must not wait for it.
    _checkVersions();

    // Bring up the user socket: it subscribes to the session and opens the
    // WebSocket `/ws/user/<id>/` as soon as a logged-in profile appears.
    _startUserSocket();

    if (mounted) setState(() => _ready = true);
  }

  /// Loads the encryption key list (id, name, check phrase).
  ///
  /// Only for logged-in users: without a session the request is guaranteed to
  /// return 401 and would raise a spurious "session expired" on login.
  Future<void> _loadEncryptionKeys() async {
    try {
      final auth = Modular.tryGet<AuthCubit>();
      final keys = Modular.tryGet<EncryptionKeysCubit>();
      if (auth == null || keys == null) return;
      if (!auth.state.isLoggedIn) return;
      await keys.load();
    } catch (_) {
      // Keys are no reason to break the start. An encrypted field loads them
      // itself.
    }
  }

  /// Pulls the backend version and decides whether to warn.
  ///
  /// The error is swallowed on purpose: an unavailable `/api/version/` (old
  /// backend, dropped connection) is no reason to break the app start.
  Future<void> _checkVersions() async {
    final versions = Modular.tryGet<VersionRepository>();
    if (versions == null) return;

    try {
      await versions.load();
    } catch (_) {
      return;
    }

    if (!mounted || !versions.isMismatch) return;

    // Already warned about this exact pair — do not repeat on every start.
    // The user has seen the message, the decision is theirs.
    final alreadyShown = await versions.wasMismatchShown();
    if (alreadyShown || !mounted) return;

    await versions.markMismatchShown();
    if (!mounted) return;
    setState(() => _versionMismatch = true);
  }

  /// Hides the banner. The "already shown" flag is set — it will not appear
  /// again during this run.
  void _dismissVersionMismatch() => setState(() => _versionMismatch = false);

  /// Creates [UserSocketCubit] so it starts watching the session.
  ///
  /// The cubit renders nothing — it only keeps the socket in line with the
  /// auth state. Here we force it to be instantiated on start.
  void _startUserSocket() {
    try {
      Modular.get<UserSocketCubit>();
    } catch (_) {
      // The socket is not critical for the app — continue silently.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Until initialisation finishes — just the logo and a spinner, no router:
    // then no screen makes a request without a token.
    if (!_ready) return const _BootSplash();

    // BlocBuilder is here, around MaterialApp: switching the theme must
    // repaint the whole app, not a single screen.
    final settings = Modular.get<SettingsCubit>();
    final auth = Modular.get<AuthCubit>();
    final versions = Modular.get<VersionRepository>();

    return BlocListener<AuthCubit, AuthState>(
      bloc: auth,
      // Two side effects: the profile language (a listener, not a builder —
      // the tree must not rebuild) and leaving to login when the session ends.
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
          // The notice host sits above all screens: short alerts (e.g.
          // "training created") are visible regardless of navigation.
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

  /// Leaves from any screen once the session has ended.
  ///
  /// Two different causes — two different destinations:
  /// - the server rejected the token (`AuthCubit.sessionExpired`) → a
  ///   **separate screen** "session expired": the user must see what happened;
  /// - the user logged out → the login form straight away, nothing to explain.
  ///
  /// The decision is made **here**, not on the screens: a token rejection
  /// affects the whole app at once and no screen should know about it.
  void _leaveToLoginOnSignOut(AuthState state) {
    final session = state.session;
    final loggedIn = session.access != null && session.access!.isNotEmpty;
    // While the session is alive — do not leave. The "user -> null" change on
    // logout fits as well: the tokens are gone.
    if (loggedIn) return;

    final loginPath = LoginRoute().path();
    final expiredPath = SessionExpiredRoute().path();

    // The guard covers both destinations: from the "session expired" screen we
    // do not go there again, from login we do not go to login. `null` (the
    // router has not built a stack yet) matches nothing — we leave as usual.
    final current = currentRoutePath();
    if (current == loginPath || current == expiredPath) return;

    final target = Modular.get<AuthCubit>().sessionExpired
        ? expiredPath
        : loginPath;

    // `false` so that "back" does not return to a screen whose token is
    // already invalid.
    Modular.to.pushNamedAndRemoveUntil(target, (_) => false);
  }

  /// Sets the locale from the profile language (`user.language`, e.g. `"ru"`).
  ///
  /// Applied only when the language is supported and differs from the current
  /// one — otherwise `setLocale` would fire on every state and overwrite the
  /// language chosen manually in settings.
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

/// A minimal splash during initialisation, before the router is built.
///
/// Wrapped in its own `MaterialApp` (no `router`): outside one, `Text` and
/// `CircularProgressIndicator` have neither a theme nor a `Directionality`.
/// The theme here is a light placeholder — the user's choice is not read yet.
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

/// The version-mismatch banner above the whole screen tree.
///
/// A separate widget rather than a `Column` inside `builder`: when there is no
/// warning the route tree is not wrapped in a redundant `Column` and keeps its
/// vertical stretch.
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
