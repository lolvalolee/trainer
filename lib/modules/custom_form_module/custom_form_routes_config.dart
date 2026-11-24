import '../routes_interface.dart';

/// The routes of the custom forms module.
class CustomFormRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/customFormModule/';
}

/// The custom form list.
class CustomFormsListRoute extends RouteDestination {
  static const String scheme = '${CustomFormRoutesConfig.route}list';

  @override
  String path() => '${CustomFormRoutesConfig.moduleRoute}list';
}

/// The form creation screen (editing is not provided yet).
class CustomFormCreateRoute extends RouteDestination {
  static const String scheme = '${CustomFormRoutesConfig.route}create';

  @override
  String path() => '${CustomFormRoutesConfig.moduleRoute}create';
}
