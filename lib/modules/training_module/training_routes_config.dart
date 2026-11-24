import '../routes_interface.dart';

/// The routes of the training module.
class TrainingRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/trainingModule/';
}

/// The training list screen.
class TrainingListRoute extends RouteDestination {
  /// The template used to register the route (without the module prefix).
  static const String scheme = '${TrainingRoutesConfig.route}list';

  @override
  String path() => '${TrainingRoutesConfig.moduleRoute}list';
}

/// The training details screen. The id travels as a path parameter (`:id`).
///
/// A path, not `arguments`: Modular expects a map in `arguments`, so a number
/// never arrives there. A path parameter always comes as a string — it is parsed
/// in the router.
class TrainingDetailRoute extends RouteDestination {
  TrainingDetailRoute(this.trainingId);

  final int trainingId;

  /// The template used to register the route (without the module prefix).
  static const String scheme = '${TrainingRoutesConfig.route}detail/:id';

  @override
  String path() => '${TrainingRoutesConfig.moduleRoute}detail/$trainingId';

  @override
  Object? args() => null;
}

/// The training creation screen. No fields yet — just the frame.
class TrainingCreateRoute extends RouteDestination {
  /// The template used to register the route (without the module prefix).
  static const String scheme = '${TrainingRoutesConfig.route}create';

  @override
  String path() => '${TrainingRoutesConfig.moduleRoute}create';
}

