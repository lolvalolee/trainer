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

/// Экран «сессия истекла».
///
/// Сюда приводит серверный отказ по токену (`AuthGuard.isExpired`, сейчас —
/// только 401) с любого экрана, кроме входа. Отдельный маршрут, а не форма
/// входа: пользователь должен увидеть, что произошло, прежде чем вводить
/// пароль заново.
class SessionExpiredRoute extends RouteDestination {
  static const String scheme = '${LoginRoutesConfig.route}session-expired';

  @override
  String path() => '${LoginRoutesConfig.moduleRoute}session-expired';
}
