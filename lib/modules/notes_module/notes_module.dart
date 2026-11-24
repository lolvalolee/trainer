import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/content_type_repository.dart';
import '../../data/repositories/note_repository.dart';
import '../../data/services/note_api.dart';
import '../../domain/models/related_object.dart';
import '../core_module.dart';
import 'cubits/notes/notes_cubit.dart';
import 'notes_routes_config.dart';
import 'screens/note_create/note_create_screen.dart';
import 'screens/notes/notes_screen.dart';

/// The "notes" feature: its own api, repository, cubit and screen.
///
/// It depends on [CoreModule] — for `AuthRepository` (to take the token).
class NotesModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(NoteApi.new);
    i.addLazySingleton(
      () => NoteRepository(
        api: i<NoteApi>(),
        // The content type directory is shared by the app — taken from the
        // core.
        contentTypes: i<ContentTypeRepository>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => NotesCubit(repository: i<NoteRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      NotesListRoute.scheme,
      child: (_) => const NotesScreen(),
    );
    r.child(
      NoteCreateRoute.scheme,
      child: (_) => NoteCreateScreen(
        related: Modular.args.data as RelatedObject?,
      ),
    );
  }
}
