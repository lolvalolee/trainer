import '../routes_interface.dart';

/// Маршрути модуля привычок.
class HabitsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/habitsModule/';
}

/// Список привычок.
class HabitsListRoute extends RouteDestination {
  static const String scheme = '${HabitsRoutesConfig.route}list';

  @override
  String path() => '${HabitsRoutesConfig.moduleRoute}list';
}

/// Екран створення привычки.
class HabitCreateRoute extends RouteDestination {
  static const String scheme = '${HabitsRoutesConfig.route}create';

  @override
  String path() => '${HabitsRoutesConfig.moduleRoute}create';
}
