import '../routes_interface.dart';

/// The routes of the login module.
class LoginRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/loginModule/';
}

/// The login screen. The splash leads here when the user is not authorised.
class LoginRoute extends RouteDestination {
  static const String scheme = '${LoginRoutesConfig.route}login';

  @override
  String path() => '${LoginRoutesConfig.moduleRoute}login';
}

/// The "session expired" screen.
///
/// A token rejection (`AuthGuard.isExpired`, 401 only, for now) from any screen
/// except login leads here. A separate route rather than the login form: the
/// user must see what happened before typing the password again.
class SessionExpiredRoute extends RouteDestination {
  static const String scheme = '${LoginRoutesConfig.route}session-expired';

  @override
  String path() => '${LoginRoutesConfig.moduleRoute}session-expired';
}
