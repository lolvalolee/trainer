import '../routes_interface.dart';

/// Маршрути модуля вправ.
class ExercisesRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/exercisesModule/';
}

/// Список вправ. Сюди веде кнопка на dashboard.
class ExercisesListRoute extends RouteDestination {
  static const String scheme = '${ExercisesRoutesConfig.route}list';

  @override
  String path() => '${ExercisesRoutesConfig.moduleRoute}list';
}
