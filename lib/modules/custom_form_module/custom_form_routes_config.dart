import '../routes_interface.dart';

/// Маршрути модуля произвольных форм.
class CustomFormRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/customFormModule/';
}

/// Список произвольных форм.
class CustomFormsListRoute extends RouteDestination {
  static const String scheme = '${CustomFormRoutesConfig.route}list';

  @override
  String path() => '${CustomFormRoutesConfig.moduleRoute}list';
}

/// Екран створення форми (редагування поки не передбачено).
class CustomFormCreateRoute extends RouteDestination {
  static const String scheme = '${CustomFormRoutesConfig.route}create';

  @override
  String path() => '${CustomFormRoutesConfig.moduleRoute}create';
}
