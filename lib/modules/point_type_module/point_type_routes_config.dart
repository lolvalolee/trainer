import '../routes_interface.dart';

/// The routes of the point type module.
class PointTypeRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/pointTypeModule/';
}

/// The point type list. The "rewards → point types" menu item leads here.
class PointTypeListRoute extends RouteDestination {
  static const String scheme = '${PointTypeRoutesConfig.route}list';

  @override
  String path() => '${PointTypeRoutesConfig.moduleRoute}list';
}

/// The point type form screen — shared by creating and editing.
///
/// Without [pointTypeId] it creates; with it it edits (the screen finds the type
/// in the cubit state by id). As for exercises, the id travels as a **path
/// parameter**, because Modular's `arguments` expects a map, not a scalar.
class PointTypeFormRoute extends RouteDestination {
  PointTypeFormRoute({this.pointTypeId});

  final int? pointTypeId;

  /// The template used to register the route (without the module prefix).
  static const String createScheme = '${PointTypeRoutesConfig.route}form';
  static const String editScheme = '${PointTypeRoutesConfig.route}form/:id';

  @override
  String path() => pointTypeId == null
      ? '${PointTypeRoutesConfig.moduleRoute}form'
      : '${PointTypeRoutesConfig.moduleRoute}form/$pointTypeId';
}
