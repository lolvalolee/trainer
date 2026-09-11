import '../routes_interface.dart';

/// Маршрути модуля входу.
class LoginRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/loginModule/';
}

/// Екран входу. Сюди веде заставка, якщо користувач не авторизований.
class LoginRoute extends RouteDestination {
  static const String scheme = '${LoginRoutesConfig.route}login';

  @override
  String path() => '${LoginRoutesConfig.moduleRoute}login';
}
