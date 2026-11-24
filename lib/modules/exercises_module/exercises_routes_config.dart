import '../routes_interface.dart';

/// The routes of the exercises module.
class ExercisesRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/exercisesModule/';
}

/// The exercise list. A button on the dashboard leads here.
class ExercisesListRoute extends RouteDestination {
  static const String scheme = '${ExercisesRoutesConfig.route}list';

  @override
  String path() => '${ExercisesRoutesConfig.moduleRoute}list';
}

/// The exercise form screen — shared by creating and editing.
///
/// Without [exerciseId] it creates; with it it edits (the screen takes the
/// exercise from the cubit's state by id). As in trainings, the id travels as a
/// **path parameter**, because `arguments` in Modular expects a map, not a
/// scalar.
class ExerciseFormRoute extends RouteDestination {
  ExerciseFormRoute({this.exerciseId});

  final int? exerciseId;

  /// The template for registering the route (without the module prefix).
  static const String createScheme = '${ExercisesRoutesConfig.route}form';
  static const String editScheme = '${ExercisesRoutesConfig.route}form/:id';

  @override
  String path() => exerciseId == null
      ? '${ExercisesRoutesConfig.moduleRoute}form'
      : '${ExercisesRoutesConfig.moduleRoute}form/$exerciseId';
}
