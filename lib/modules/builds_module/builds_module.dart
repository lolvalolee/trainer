import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/frontend_build_repository.dart';
import '../../data/services/frontend_build_api.dart';
import '../core_module.dart';
import '../private_settings_module/private_settings_module.dart';
import 'builds_routes_config.dart';
import 'cubits/builds_cubit.dart';
import 'screens/builds/builds_screen.dart';

/// The frontend fork builds feature: its own api, repository, cubit and
/// screen.
///
/// It depends on [AuthRepository] (from [CoreModule]) for the `access` token.
/// [PrivateSettingsModule] is imported for `PrivateSettingsCubit`, which the
/// screen reads to know whether `frontend_fork` is set.
class BuildsModule extends Module {
  @override
  List<Module> get imports => [
        CoreModule(),
        PrivateSettingsModule(),
      ];

  @override
  void binds(i) {
    i.addLazySingleton(FrontendBuildApi.new);
    i.addLazySingleton(
      () => FrontendBuildRepository(
        api: i<FrontendBuildApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => BuildsCubit(repository: i<FrontendBuildRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      BuildsListRoute.scheme,
      child: (_) => const BuildsScreen(),
    );
  }
}
