import '../routes_interface.dart';

/// Маршрути модуля «Календар».
class CalendarRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/calendarModule/';
}

/// Календар: сітка місяця з подіями.
class CalendarRoute extends RouteDestination {
  static const String scheme = '${CalendarRoutesConfig.route}calendar';

  @override
  String path() => '${CalendarRoutesConfig.moduleRoute}calendar';
}

/// Створення события. Id регулярной події — необовʼязковий аргумент шляху:
/// якщо прийшли з її екрана, поле `regular_event` буде заповнене.
class EventCreateRoute extends RouteDestination {
  EventCreateRoute({this.regularEventId});

  final int? regularEventId;

  static const String scheme = '${CalendarRoutesConfig.route}event/create';

  @override
  String path() => regularEventId == null
      ? '${CalendarRoutesConfig.moduleRoute}event/create'
      : '${CalendarRoutesConfig.moduleRoute}event/create?regular_event=$regularEventId';
}

/// Редагування события. Id — `:id` у маршруті, а событие форма довантажує сама
/// (`GET /api/event/<id>/`), бо з календаря прилітає лише id.
class EventEditRoute extends RouteDestination {
  EventEditRoute(this.id);

  final int id;

  static const String scheme = '${CalendarRoutesConfig.route}event/edit/:id';

  @override
  String path() => '${CalendarRoutesConfig.moduleRoute}event/edit/$id';
}
