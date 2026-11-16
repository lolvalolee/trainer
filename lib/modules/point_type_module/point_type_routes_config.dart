import '../routes_interface.dart';

/// Маршрути модуля типів нагород.
class PointTypeRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/pointTypeModule/';
}

/// Список типів нагород. Сюди веде пункт «Награды → Point type».
class PointTypeListRoute extends RouteDestination {
  static const String scheme = '${PointTypeRoutesConfig.route}list';

  @override
  String path() => '${PointTypeRoutesConfig.moduleRoute}list';
}

/// Екран форми типу нагороди — спільний для створення й редагування.
///
/// Без [pointTypeId] — створення; з ним — редагування (екран дістає тип зі
/// стану кубіта за id). Як і у вправах, id їде **параметром шляху**, бо
/// `arguments` у Modular очікує мапу, а не скаляр.
class PointTypeFormRoute extends RouteDestination {
  PointTypeFormRoute({this.pointTypeId});

  final int? pointTypeId;

  /// Шаблон для реєстрації маршруту (без префікса модуля).
  static const String createScheme = '${PointTypeRoutesConfig.route}form';
  static const String editScheme = '${PointTypeRoutesConfig.route}form/:id';

  @override
  String path() => pointTypeId == null
      ? '${PointTypeRoutesConfig.moduleRoute}form'
      : '${PointTypeRoutesConfig.moduleRoute}form/$pointTypeId';
}
