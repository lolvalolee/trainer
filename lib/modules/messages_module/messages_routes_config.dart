import '../routes_interface.dart';

/// The routes of the messages module.
class MessagesRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/messagesModule/';
}

/// The message list.
class MessagesListRoute extends RouteDestination {
  static const String scheme = '${MessagesRoutesConfig.route}list';

  @override
  String path() => '${MessagesRoutesConfig.moduleRoute}list';
}
