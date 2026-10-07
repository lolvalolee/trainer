import '../routes_interface.dart';

/// Маршрути модуля записок.
class NotesRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/notesModule/';
}

/// Список записок.
class NotesListRoute extends RouteDestination {
  static const String scheme = '${NotesRoutesConfig.route}list';

  @override
  String path() => '${NotesRoutesConfig.moduleRoute}list';
}

/// Екран створення записки.
class NoteCreateRoute extends RouteDestination {
  static const String scheme = '${NotesRoutesConfig.route}create';

  @override
  String path() => '${NotesRoutesConfig.moduleRoute}create';
}
