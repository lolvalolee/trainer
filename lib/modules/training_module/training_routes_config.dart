import '../routes_interface.dart';

/// Маршрути модуля тренувань.
class TrainingRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/trainingModule/';
}

/// Екран деталей тренування. Передає `int` id як аргумент переходу.
class TrainingDetailRoute extends RouteDestination {
  TrainingDetailRoute(this.trainingId);

  final int trainingId;

  static const String scheme = '${TrainingRoutesConfig.route}detail';

  @override
  String path() => '${TrainingRoutesConfig.moduleRoute}detail';

  @override
  Object? args() => trainingId;
}

