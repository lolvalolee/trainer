import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/script_repository.dart';
import '../../data/services/script_api.dart';
import '../core_module.dart';
import 'cubits/scripts/scripts_cubit.dart';
import 'scripts_routes_config.dart';
import 'screens/script_create/script_create_screen.dart';
import 'screens/scripts/scripts_screen.dart';

/// Фіча «скрипти»: свій api, репозиторій, кубіт і екран.
///
/// Залежить від [CoreModule] — заради `AuthRepository` (щоб брати токен).
class ScriptsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(ScriptApi.new);
    i.addLazySingleton(
      () => ScriptRepository(
        api: i<ScriptApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => ScriptsCubit(repository: i<ScriptRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      ScriptsListRoute.scheme,
      child: (_) => const ScriptsScreen(),
    );
    r.child(
      ScriptCreateRoute.scheme,
      child: (_) => const ScriptCreateScreen(),
    );
  }
}
