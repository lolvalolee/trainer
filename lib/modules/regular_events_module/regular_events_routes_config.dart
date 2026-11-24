import '../routes_interface.dart';

/// The routes of the regular events module.
class RegularEventsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/regularEventsModule/';
}

/// The regular events list.
class RegularEventsListRoute extends RouteDestination {
  static const String scheme = '${RegularEventsRoutesConfig.route}list';

  @override
  String path() => '${RegularEventsRoutesConfig.moduleRoute}list';
}

/// The regular event form screen (creating and editing).
class RegularEventCreateRoute extends RouteDestination {
  static const String scheme = '${RegularEventsRoutesConfig.route}create';

  @override
  String path() => '${RegularEventsRoutesConfig.moduleRoute}create';
}

/// The regular event details screen.
class RegularEventDetailRoute extends RouteDestination {
  RegularEventDetailRoute(this.id);

  /// The event id — taken from `:id` in the route.
  final int id;

  static const String scheme = '${RegularEventsRoutesConfig.route}detail/:id';

  @override
  String path() => '${RegularEventsRoutesConfig.moduleRoute}detail/$id';
}

/// The condition form for a regular event. The event id travels as a path
/// parameter.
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

