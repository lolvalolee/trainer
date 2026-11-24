import '../routes_interface.dart';

/// The routes of the conditions module.
class ConditionsRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/conditionsModule/';
}

/// The condition list. The "Tools → Conditions" menu item leads here.
class ConditionsListRoute extends RouteDestination {
  static const String scheme = '${ConditionsRoutesConfig.route}list';

  @override
  String path() => '${ConditionsRoutesConfig.moduleRoute}list';
}
