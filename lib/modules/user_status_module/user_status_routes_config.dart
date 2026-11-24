import '../routes_interface.dart';

/// The routes of the user status module.
class UserStatusRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/userStatusModule/';
}

/// The status list. The "Personal → Status" menu item leads here.
class UserStatusListRoute extends RouteDestination {
  static const String scheme = '${UserStatusRoutesConfig.route}list';

  @override
  String path() => '${UserStatusRoutesConfig.moduleRoute}list';
}

/// The status creation screen. Opened by the add button in the list.
class UserStatusFormRoute extends RouteDestination {
  static const String scheme = '${UserStatusRoutesConfig.route}form';

  @override
  String path() => '${UserStatusRoutesConfig.moduleRoute}form';
}
