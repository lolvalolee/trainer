import '../routes_interface.dart';

/// The routes of the calendar module.
class CalendarRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/calendarModule/';
}

/// The calendar: a month grid with the events.
class CalendarRoute extends RouteDestination {
  static const String scheme = '${CalendarRoutesConfig.route}calendar';

  @override
  String path() => '${CalendarRoutesConfig.moduleRoute}calendar';
}

/// Creating an event. The regular event id is an optional path query: when the
/// form is opened from that event's screen, `regular_event` is prefilled.
class EventCreateRoute extends RouteDestination {
  EventCreateRoute({this.regularEventId});

  final int? regularEventId;

  static const String scheme = '${CalendarRoutesConfig.route}event/create';

  @override
  String path() => regularEventId == null
      ? '${CalendarRoutesConfig.moduleRoute}event/create'
      : '${CalendarRoutesConfig.moduleRoute}event/create?regular_event=$regularEventId';
}

/// Editing an event. The id is `:id` in the route; the form loads the event
/// itself (`GET /api/event/<id>/`), because the calendar only carries the id.
class EventEditRoute extends RouteDestination {
  EventEditRoute(this.id);

  final int id;

  static const String scheme = '${CalendarRoutesConfig.route}event/edit/:id';

  @override
  String path() => '${CalendarRoutesConfig.moduleRoute}event/edit/$id';
}
