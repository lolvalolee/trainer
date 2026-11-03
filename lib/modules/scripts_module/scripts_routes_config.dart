import '../routes_interface.dart';

/// Маршрути модуля скриптів.
class ScriptsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/scriptsModule/';
}

/// Список скриптів.
class ScriptsListRoute extends RouteDestination {
  static const String scheme = '${ScriptsRoutesConfig.route}list';

  @override
  String path() => '${ScriptsRoutesConfig.moduleRoute}list';
}

/// Екран створення скрипта-обробника.
class ScriptCreateRoute extends RouteDestination {
  static const String scheme = '${ScriptsRoutesConfig.route}create';

  @override
  String path() => '${ScriptsRoutesConfig.moduleRoute}create';
}

