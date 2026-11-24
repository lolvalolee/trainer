import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/current_event_repository.dart';
import '../../data/repositories/main_page_display_repository.dart';
import '../../data/services/current_event_api.dart';
import '../core_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import '../messages_module/messages_module.dart';
import '../training_module/training_module.dart';
import 'cubits/current_events/current_events_cubit.dart';
import 'cubits/main_page_display/main_page_display_cubit.dart';
import 'dashboard_routes_config.dart';
import 'screens/dashboard/dashboard_screen.dart';

/// The dashboard feature: its own screen and routes.
///
/// It imports [TrainingModule] because it shows the training list and takes
/// [TrainingCubit] from there. So the dashboard owns no foreign logic — it only
/// consumes it. [EncryptionKeysModule] is imported for `EncryptionKeysCubit`:
/// the dashboard loads the keys on start and the icon in the app bar shows their
/// state.
class DashboardModule extends Module {
  @override
  List<Module> get imports => [
        CoreModule(),
        TrainingModule(),
        EncryptionKeysModule(),
        MessagesModule(),
      ];

  @override
  void binds(i) {
    i.addLazySingleton(
      () => MainPageDisplayCubit(repository: i<MainPageDisplayRepository>()),
    );
    i.addLazySingleton(CurrentEventApi.new);
    i.addLazySingleton(
      () => CurrentEventRepository(
        api: i<CurrentEventApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => CurrentEventsCubit(repository: i<CurrentEventRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      DashboardRoute.scheme,
      child: (_) => const DashboardScreen(),
    );
  }
}

