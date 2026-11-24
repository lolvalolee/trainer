import '../routes_interface.dart';

/// The routes of the notes module.
class NotesRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/notesModule/';
}

/// The note list.
class NotesListRoute extends RouteDestination {
  static const String scheme = '${NotesRoutesConfig.route}list';

  @override
  String path() => '${NotesRoutesConfig.moduleRoute}list';
}

/// The note creation screen.
class NoteCreateRoute extends RouteDestination {
  static const String scheme = '${NotesRoutesConfig.route}create';

  @override
  String path() => '${NotesRoutesConfig.moduleRoute}create';
}
