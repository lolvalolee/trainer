import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/current_event_repository.dart';
import '../../data/repositories/regular_event_repository.dart';
import '../../data/services/condition_api.dart';
import '../../data/services/current_event_api.dart';
import '../../data/services/handler_api.dart';
import '../../data/services/regular_event_api.dart';
import '../core_module.dart';
import 'calendar_routes_config.dart';
import 'cubits/calendar/calendar_cubit.dart';
import 'cubits/event_form/event_form_cubit.dart';
import 'screens/calendar/calendar_screen.dart';
import 'screens/event_form/event_form_screen.dart';

/// Фіча «Календар»: сітка з подіями й форма события.
///
/// Залежить від [CoreModule] — заради `AuthRepository` (токен і зона профілю).
class CalendarModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(CurrentEventApi.new);
    i.addLazySingleton(
      () => CurrentEventRepository(
        api: i<CurrentEventApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => CalendarCubit(repository: i<CurrentEventRepository>()),
    );
    i.addLazySingleton(
      () => EventFormCubit(repository: i<CurrentEventRepository>()),
    );

    // Список регулярних подій потрібен лише як варіанти поля `regular_event`.
    // Репозиторій тут власний (той самий `/api/regular-event/`), щоб не тягти
    // залежність від модуля регулярних подій. Умови й обробники формі не
    // потрібні — конструктор вимагає їх, тож даємо справжні api.
    i.addLazySingleton(RegularEventApi.new);
    i.addLazySingleton(ConditionApi.new);
    i.addLazySingleton(HandlerApi.new);
    i.addLazySingleton(
      () => RegularEventRepository(
        api: i<RegularEventApi>(),
        conditionApi: i<ConditionApi>(),
        handlerApi: i<HandlerApi>(),
        auth: i<AuthRepository>(),
      ),
    );
  }

  @override
  void routes(r) {
    r.child(
      CalendarRoute.scheme,
      child: (_) => const CalendarScreen(),
    );
    r.child(
      EventCreateRoute.scheme,
      child: (_) => EventFormScreen(
        regularEventId: int.tryParse(
          Modular.args.uri.queryParameters['regular_event'] ?? '',
        ),
      ),
    );
    r.child(
      EventEditRoute.scheme,
      child: (_) => EventFormScreen(
        eventId: int.parse(Modular.args.params['id'] as String),
      ),
    );
  }
}
