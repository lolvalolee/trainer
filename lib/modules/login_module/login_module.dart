import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import 'login_routes_config.dart';
import 'screens/login/login_screen.dart';
import 'screens/session_expired/session_expired_screen.dart';

/// The login feature.
///
/// It declares no binds of its own: the auth state ([AuthCubit]) is shared by the
/// whole app and lives in [CoreModule].
class LoginModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void routes(r) {
    r.child(
      LoginRoute.scheme,
      child: (_) => const LoginScreen(),
    );
    r.child(
      SessionExpiredRoute.scheme,
      child: (_) => const SessionExpiredScreen(),
    );
  }
}
