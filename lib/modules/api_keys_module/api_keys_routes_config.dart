import '../routes_interface.dart';

/// The routes of the API keys module.
class ApiKeysRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/apiKeysModule/';
}

/// The API key list. The "Tools → API keys" menu item leads here.
class ApiKeysListRoute extends RouteDestination {
  static const String scheme = '${ApiKeysRoutesConfig.route}list';

  @override
  String path() => '${ApiKeysRoutesConfig.moduleRoute}list';
}

/// The API key creation screen. Opened by the add button in the list.
class ApiKeyFormRoute extends RouteDestination {
  static const String scheme = '${ApiKeysRoutesConfig.route}form';

  @override
  String path() => '${ApiKeysRoutesConfig.moduleRoute}form';
}
