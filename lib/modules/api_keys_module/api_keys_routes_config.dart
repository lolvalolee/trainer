import '../routes_interface.dart';

/// Маршрути модуля API-ключів.
class ApiKeysRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/apiKeysModule/';
}

/// Список API-ключів. Сюди веде пункт «Інструменти → API ключі».
class ApiKeysListRoute extends RouteDestination {
  static const String scheme = '${ApiKeysRoutesConfig.route}list';

  @override
  String path() => '${ApiKeysRoutesConfig.moduleRoute}list';
}

/// Екран створення API-ключа. Відкривається кнопкою «Додати» зі списку.
class ApiKeyFormRoute extends RouteDestination {
  static const String scheme = '${ApiKeysRoutesConfig.route}form';

  @override
  String path() => '${ApiKeysRoutesConfig.moduleRoute}form';
}
