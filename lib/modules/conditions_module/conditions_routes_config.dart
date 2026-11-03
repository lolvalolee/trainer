import '../routes_interface.dart';

/// Маршрути модуля умов.
class ConditionsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/conditionsModule/';
}

/// Список умов. Сюди веде пункт «Інструменти → Условия».
class ConditionsListRoute extends RouteDestination {
  static const String scheme = '${ConditionsRoutesConfig.route}list';

  @override
  String path() => '${ConditionsRoutesConfig.moduleRoute}list';
}
