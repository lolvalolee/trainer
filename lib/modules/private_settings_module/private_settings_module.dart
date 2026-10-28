import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/private_settings_repository.dart';
import '../../data/services/private_settings_api.dart';
import '../core_module.dart';
import 'cubits/private_settings_cubit.dart';
import 'private_settings_routes_config.dart';
import 'screens/private_settings/private_settings_screen.dart';

/// Фіча «приватні налаштування»: свій api, репозиторій, кубіт і екран.
///
/// Залежить від [AuthRepository] (з [CoreModule]) — щоб брати `access`-токен
/// для захищених запитів.
class PrivateSettingsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(PrivateSettingsApi.new);
    i.addLazySingleton(
      () => PrivateSettingsRepository(
        api: i<PrivateSettingsApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => PrivateSettingsCubit(repository: i<PrivateSettingsRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      PrivateSettingsRoute.scheme,
      child: (_) => const PrivateSettingsScreen(),
    );
  }
}
