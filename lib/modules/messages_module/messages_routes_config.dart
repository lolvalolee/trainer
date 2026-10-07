import '../routes_interface.dart';

/// Маршрути модуля повідомлень.
class MessagesRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/messagesModule/';
}

/// Список повідомлень.
class MessagesListRoute extends RouteDestination {
  static const String scheme = '${MessagesRoutesConfig.route}list';

  @override
  String path() => '${MessagesRoutesConfig.moduleRoute}list';
}
