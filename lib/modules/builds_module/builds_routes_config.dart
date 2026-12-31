import '../routes_interface.dart';

/// The routes of the builds module.
class BuildsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/buildsModule/';
}

/// The build list. The "Tools → Builds" menu item leads here.
class BuildsListRoute extends RouteDestination {
  static const String scheme = '${BuildsRoutesConfig.route}list';

  @override
  String path() => '${BuildsRoutesConfig.moduleRoute}list';
}
