import '../routes_interface.dart';

/// The routes of the scripts module.
class ScriptsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/scriptsModule/';
}

/// The script list.
class ScriptsListRoute extends RouteDestination {
  static const String scheme = '${ScriptsRoutesConfig.route}list';

  @override
  String path() => '${ScriptsRoutesConfig.moduleRoute}list';
}

/// The screen creating a script handler.
class ScriptCreateRoute extends RouteDestination {
  static const String scheme = '${ScriptsRoutesConfig.route}create';

  @override
  String path() => '${ScriptsRoutesConfig.moduleRoute}create';
}

