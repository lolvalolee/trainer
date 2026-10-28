import '../routes_interface.dart';

/// Маршрути модуля приватних налаштувань.
class PrivateSettingsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/privateSettingsModule/';
}

/// Екран приватних налаштувань. Сюди веде пункт меню акаунта.
class PrivateSettingsRoute extends RouteDestination {
  static const String scheme = '${PrivateSettingsRoutesConfig.route}edit';

  @override
  String path() => '${PrivateSettingsRoutesConfig.moduleRoute}edit';
}
