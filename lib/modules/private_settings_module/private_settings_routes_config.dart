import '../routes_interface.dart';

/// The routes of the private settings module.
class PrivateSettingsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/privateSettingsModule/';
}

/// The private settings screen. An item of the account menu leads here.
class PrivateSettingsRoute extends RouteDestination {
  static const String scheme = '${PrivateSettingsRoutesConfig.route}edit';

  @override
  String path() => '${PrivateSettingsRoutesConfig.moduleRoute}edit';
}
