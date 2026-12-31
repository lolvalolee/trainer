import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/notification_transport_repository.dart';
import '../../data/repositories/private_settings_repository.dart';
import '../../data/services/notification_transport_api.dart';
import '../../data/services/private_settings_api.dart';
import '../core_module.dart';
import 'cubits/private_settings_cubit.dart';
import 'private_settings_routes_config.dart';
import 'screens/private_settings/private_settings_screen.dart';

/// The "private settings" feature: its own api, repository, cubit and screen.
///
/// It depends on [AuthRepository] (from [CoreModule]) — to take the `access`
/// token for protected requests.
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
    i.addLazySingleton(NotificationTransportApi.new);
    i.addLazySingleton(
      () => NotificationTransportRepository(
        api: i<NotificationTransportApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => PrivateSettingsCubit(
        repository: i<PrivateSettingsRepository>(),
        transports: i<NotificationTransportRepository>(),
      ),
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
