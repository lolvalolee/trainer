import '../routes_interface.dart';

/// Маршрути модуля статусів.
class UserStatusRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/userStatusModule/';
}

/// Список статусів. Сюди веде пункт «Личное → Статус».
class UserStatusListRoute extends RouteDestination {
  static const String scheme = '${UserStatusRoutesConfig.route}list';

  @override
  String path() => '${UserStatusRoutesConfig.moduleRoute}list';
}

/// Екран створення статусу. Відкривається кнопкою «Додати» зі списку.
class UserStatusFormRoute extends RouteDestination {
  static const String scheme = '${UserStatusRoutesConfig.route}form';

  @override
  String path() => '${UserStatusRoutesConfig.moduleRoute}form';
}
