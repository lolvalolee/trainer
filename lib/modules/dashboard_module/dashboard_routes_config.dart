import '../routes_interface.dart';

/// The module's routes in one file.
///
/// `scheme` is the path inside the module (how `routes` registers it); `path()`
/// is the full path with the prefix (how the outside navigates to it).
class DashboardRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/dashboardModule/';
}

/// The dashboard. The splash screen leads here once initialisation is done.
class DashboardRoute extends RouteDestination {
  static const String scheme = '${DashboardRoutesConfig.route}dashboard';

  @override
  String path() => '${DashboardRoutesConfig.moduleRoute}dashboard';
}
