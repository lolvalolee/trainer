import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/current_event_repository.dart';
import '../../data/repositories/main_page_display_repository.dart';
import '../../data/services/current_event_api.dart';
import '../../data/services/main_page_display_api.dart';
import '../core_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import '../messages_module/messages_module.dart';
import '../training_module/training_module.dart';
import 'cubits/current_events/current_events_cubit.dart';
import 'cubits/main_page_display/main_page_display_cubit.dart';
import 'dashboard_routes_config.dart';
import 'screens/dashboard/dashboard_screen.dart';

/// Фіча «головна сторінка»: свій екран, свої маршрути.
///
/// Імпортує [TrainingModule], бо показує список тренувань і бере звідти
/// [TrainingCubit]. Так dashboard не володіє чужою логікою — лише споживає її.
/// [EncryptionKeysModule] імпортовано заради `EncryptionKeysCubit`: dashboard
/// вантажить ключі на старті, а іконка в панелі показує їхній стан.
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
    i.addLazySingleton(MainPageDisplayApi.new);
    i.addLazySingleton(
      () => MainPageDisplayRepository(
        api: i<MainPageDisplayApi>(),
        auth: i<AuthRepository>(),
      ),
    );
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

