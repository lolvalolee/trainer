import '../routes_interface.dart';

/// Маршрути модуля тренувань.
class TrainingRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/trainingModule/';
}

/// Екран списку тренувань.
class TrainingListRoute extends RouteDestination {
  /// Шаблон для реєстрації маршруту (без префікса модуля).
  static const String scheme = '${TrainingRoutesConfig.route}list';

  @override
  String path() => '${TrainingRoutesConfig.moduleRoute}list';
}

/// Екран деталей тренування. Id передається як параметр шляху (`:id`).
///
/// Саме шлях, а не `arguments`: Modular очікує в `arguments` мапу, тож число
/// туди не доїжджає. Параметр у шляху завжди приходить рядком — його й
/// розбираємо в роутері.
class TrainingDetailRoute extends RouteDestination {
  TrainingDetailRoute(this.trainingId);

  final int trainingId;

  /// Шаблон для реєстрації маршруту (без префікса модуля).
  static const String scheme = '${TrainingRoutesConfig.route}detail/:id';

  @override
  String path() => '${TrainingRoutesConfig.moduleRoute}detail/$trainingId';

  @override
  Object? args() => null;
}

/// Екран створення тренування. Поки що без полів — лише каркас.
class TrainingCreateRoute extends RouteDestination {
  /// Шаблон для реєстрації маршруту (без префікса модуля).
  static const String scheme = '${TrainingRoutesConfig.route}create';

  @override
  String path() => '${TrainingRoutesConfig.moduleRoute}create';
}

