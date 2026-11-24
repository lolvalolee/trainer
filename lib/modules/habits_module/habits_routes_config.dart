import '../routes_interface.dart';

/// The routes of the habits module.
class HabitsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/habitsModule/';
}

/// The habit list.
class HabitsListRoute extends RouteDestination {
  static const String scheme = '${HabitsRoutesConfig.route}list';

  @override
  String path() => '${HabitsRoutesConfig.moduleRoute}list';
}

/// The habit creation screen.
class HabitCreateRoute extends RouteDestination {
  static const String scheme = '${HabitsRoutesConfig.route}create';

  @override
  String path() => '${HabitsRoutesConfig.moduleRoute}create';
}

/// The habit details screen. The id travels as a path parameter (`:id`).
///
/// A path, not `arguments`: Modular expects a map in `arguments`, so a number
/// never arrives there. A path parameter always comes as a string — it is parsed
/// in the router.
class HabitDetailRoute extends RouteDestination {
  HabitDetailRoute(this.habitId);

  final int habitId;

  static const String scheme = '${HabitsRoutesConfig.route}detail/:id';

  @override
  String path() => '${HabitsRoutesConfig.moduleRoute}detail/$habitId';

  @override
  Object? args() => null;
}

/// The condition form for a habit. The habit id travels as a path parameter.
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
