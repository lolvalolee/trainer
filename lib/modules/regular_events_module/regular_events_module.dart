import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/main_page_display_repository.dart';
import '../../data/repositories/regular_event_repository.dart';
import '../../data/services/main_page_display_api.dart';
import '../../data/services/regular_event_api.dart';
import '../../domain/models/regular_event.dart';
import '../core/user_socket_cubit.dart';
import '../core_module.dart';
import 'cubits/regular_events/regular_events_cubit.dart';
import 'regular_events_routes_config.dart';
import 'screens/regular_event_create/regular_event_form_screen.dart';
import 'screens/regular_events/regular_events_screen.dart';

/// Фіча «регулярні події»: свій api, репозиторій, кубіт і екрани.
///
/// Залежить від [CoreModule] — заради `AuthRepository` (токен). Ключі
/// шифрування бере з глобального інжектора, як і форма привычки.
class RegularEventsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(RegularEventApi.new);
    i.addLazySingleton(
      () => RegularEventRepository(
        api: i<RegularEventApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => RegularEventsCubit(
        repository: i<RegularEventRepository>(),
        // Канал користувача з ядра: список оновлюється «наживо» на зміни.
        userSocket: i<UserSocketCubit>(),
      ),
    );
    // Для «додати на головну» (POST /api/dashboard/assign/).
    i.addLazySingleton(MainPageDisplayApi.new);
    i.addLazySingleton(
      () => MainPageDisplayRepository(
        api: i<MainPageDisplayApi>(),
        auth: i<AuthRepository>(),
      ),
    );
  }

  @override
  void routes(r) {
    r.child(
      RegularEventsListRoute.scheme,
      child: (_) => const RegularEventsScreen(),
    );
    r.child(
      RegularEventCreateRoute.scheme,
      child: (context) {
        // Аргументом може прийти [RegularEvent] — тоді це режим редагування.
        final arg = Modular.args.data;
        return RegularEventFormScreen(
          event: arg is RegularEvent ? arg : null,
        );
      },
    );
  }
}
