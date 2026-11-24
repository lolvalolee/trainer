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

/// The calendar feature: the grid with the events and the event form.
///
/// It depends on [CoreModule] for `AuthRepository` (the token and the profile
/// timezone).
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

    // The regular event list is needed only as the options of the
    // `regular_event` field. The repository is a local one (the same
    // `/api/regular-event/`), so no dependency on the regular events module is
    // pulled in. The form needs neither conditions nor handlers — the
    // constructor requires them, so real apis are given.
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
