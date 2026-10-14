import '../routes_interface.dart';

/// Маршрути модуля регулярних подій.
class RegularEventsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/regularEventsModule/';
}

/// Список регулярних подій.
class RegularEventsListRoute extends RouteDestination {
  static const String scheme = '${RegularEventsRoutesConfig.route}list';

  @override
  String path() => '${RegularEventsRoutesConfig.moduleRoute}list';
}

/// Екран створення регулярної події.
class RegularEventCreateRoute extends RouteDestination {
  static const String scheme = '${RegularEventsRoutesConfig.route}create';

  @override
  String path() => '${RegularEventsRoutesConfig.moduleRoute}create';
}
