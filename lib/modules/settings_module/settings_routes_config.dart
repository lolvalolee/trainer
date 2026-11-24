import '../routes_interface.dart';

class SettingsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/settingsModule/';
}

class SettingsRoute extends RouteDestination {
  static const String scheme = '${SettingsRoutesConfig.route}settings';

  @override
  String path() => '${SettingsRoutesConfig.moduleRoute}settings';
}

/// The profile editing screen.
class ProfileEditRoute extends RouteDestination {
  static const String scheme = '${SettingsRoutesConfig.route}profile/edit';

  @override
  String path() => '${SettingsRoutesConfig.moduleRoute}profile/edit';
}
