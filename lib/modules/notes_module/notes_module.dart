import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/note_repository.dart';
import '../../data/services/content_type_api.dart';
import '../../data/services/note_api.dart';
import '../../domain/models/related_object.dart';
import '../core_module.dart';
import 'cubits/notes/notes_cubit.dart';
import 'notes_routes_config.dart';
import 'screens/note_create/note_create_screen.dart';
import 'screens/notes/notes_screen.dart';

/// Фіча «записки»: свій api, репозиторій, кубіт і екран.
///
/// Залежить від [CoreModule] — заради `AuthRepository` (щоб брати токен).
class NotesModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(NoteApi.new);
    i.addLazySingleton(ContentTypeApi.new);
    i.addLazySingleton(
      () => NoteRepository(
        api: i<NoteApi>(),
        contentTypeApi: i<ContentTypeApi>(),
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
