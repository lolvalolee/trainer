import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/api_key_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/services/api_key_api.dart';
import '../core_module.dart';
import 'api_keys_routes_config.dart';
import 'cubits/api_keys_cubit.dart';
import 'screens/api_key_form/api_key_form_screen.dart';
import 'screens/api_keys/api_keys_screen.dart';

/// The API keys feature: its own api, repository, cubit and screens.
///
/// It depends on [AuthRepository] (from [CoreModule]) for the `access` token.
class ApiKeysModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(ApiKeyApi.new);
    i.addLazySingleton(
      () => ApiKeyRepository(
        api: i<ApiKeyApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => ApiKeysCubit(repository: i<ApiKeyRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      ApiKeysListRoute.scheme,
      child: (_) => const ApiKeysScreen(),
    );
    r.child(
      ApiKeyFormRoute.scheme,
      child: (_) => const ApiKeyFormScreen(),
    );
  }
}
