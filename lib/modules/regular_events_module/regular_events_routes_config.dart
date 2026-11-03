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

/// Екран перегляду регулярної події.
class RegularEventDetailRoute extends RouteDestination {
  RegularEventDetailRoute(this.id);

  /// Id події — беремо з `:id` у маршруті.
  final int id;

  static const String scheme = '${RegularEventsRoutesConfig.route}detail/:id';

  @override
  String path() => '${RegularEventsRoutesConfig.moduleRoute}detail/$id';
}

/// Екран створення умови для регулярної події. Id події — параметром шляху.
class RegularEventConditionCreateRoute extends RouteDestination {
  RegularEventConditionCreateRoute(this.eventId);

  final int eventId;

  static const String scheme =
      '${RegularEventsRoutesConfig.route}detail/:id/condition/create';

  @override
  String path() =>
      '${RegularEventsRoutesConfig.moduleRoute}detail/$eventId/condition/create';

  @override
  Object? args() => null;
}

