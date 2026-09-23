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

/// Екран форми вправи — спільний для створення й редагування.
///
/// Без [exerciseId] — створення; з ним — редагування (екран дістає вправу зі
/// стану кубіта за id). Як і в тренуваннях, id їде **параметром шляху**, бо
/// `arguments` у Modular очікує мапу, а не скаляр.
class ExerciseFormRoute extends RouteDestination {
  ExerciseFormRoute({this.exerciseId});

  final int? exerciseId;

  /// Шаблон для реєстрації маршруту (без префікса модуля).
  static const String createScheme = '${ExercisesRoutesConfig.route}form';
  static const String editScheme = '${ExercisesRoutesConfig.route}form/:id';

  @override
  String path() => exerciseId == null
      ? '${ExercisesRoutesConfig.moduleRoute}form'
      : '${ExercisesRoutesConfig.moduleRoute}form/$exerciseId';
}
