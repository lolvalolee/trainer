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

/// Екран деталей привычки. Id передається як параметр шляху (`:id`).
///
/// Саме шлях, а не `arguments`: Modular очікує в `arguments` мапу, тож число
/// туди не доїжджає. Параметр у шляху завжди приходить рядком — його й
/// розбираємо в роутері.
class HabitDetailRoute extends RouteDestination {
  HabitDetailRoute(this.habitId);

  final int habitId;

  static const String scheme = '${HabitsRoutesConfig.route}detail/:id';

  @override
  String path() => '${HabitsRoutesConfig.moduleRoute}detail/$habitId';

  @override
  Object? args() => null;
}

/// Екран створення умови для привычки. Id привычки — параметром шляху.
class ConditionCreateRoute extends RouteDestination {
  ConditionCreateRoute(this.habitId);

  final int habitId;

  static const String scheme =
      '${HabitsRoutesConfig.route}detail/:id/condition/create';

  @override
  String path() =>
      '${HabitsRoutesConfig.moduleRoute}detail/$habitId/condition/create';

  @override
  Object? args() => null;
}
