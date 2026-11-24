import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/content_type_repository.dart';
import '../../data/repositories/current_event_repository.dart';
import '../../data/repositories/regular_event_repository.dart';
import '../../data/repositories/sub_task_repository.dart';
import '../../data/services/condition_api.dart';
import '../../data/services/handler_api.dart';
import '../../data/services/current_event_api.dart';
import '../../data/services/regular_event_api.dart';
import '../../data/services/sub_task_api.dart';
import '../../domain/models/regular_event.dart';
import '../core/user_socket_cubit.dart';
import '../core_module.dart';
import 'cubits/regular_event_detail/regular_event_detail_cubit.dart';
import 'cubits/regular_events/regular_events_cubit.dart';
import 'cubits/sub_tasks/sub_tasks_cubit.dart';
import 'regular_events_routes_config.dart';
import 'screens/regular_event_condition_create/regular_event_condition_form_screen.dart';
import 'screens/regular_event_create/regular_event_form_screen.dart';
import 'screens/regular_event_detail/regular_event_detail_screen.dart';
import 'screens/regular_events/regular_events_screen.dart';

/// The regular events feature: its own api, repository, cubit and screens.
///
/// It depends on [CoreModule] for `AuthRepository` (the token). Encryption keys
/// are taken from the global injector, as in the habit form.
class RegularEventsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(RegularEventApi.new);
    // Conditions are the same as for habits — the shared `/api/condition/`.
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
    i.addLazySingleton(
      () => RegularEventsCubit(
        repository: i<RegularEventRepository>(),
        // The user socket from the core: the list updates live on changes.
        userSocket: i<UserSocketCubit>(),
      ),
    );
    // Events of a regular event (`GET /api/event/?regular_event=`) plus the
    // cubit of the details screen (the events and conditions tabs).
    i.addLazySingleton(CurrentEventApi.new);
    i.addLazySingleton(
      () => CurrentEventRepository(
        api: i<CurrentEventApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => RegularEventDetailCubit(
        repository: i<RegularEventRepository>(),
        events: i<CurrentEventRepository>(),
        contentTypes: i<ContentTypeRepository>(),
      ),
    );
    // Sub-tasks of a regular event (`/api/subtask/?regular_event=`). The cubit
    // is shared by the details screen: the tab only reads its state.
    i.addLazySingleton(SubTaskApi.new);
    i.addLazySingleton(
      () => SubTaskRepository(
        api: i<SubTaskApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => SubTasksCubit(repository: i<SubTaskRepository>()),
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
        // The argument may be a [RegularEvent] — then it is the edit mode.
        final arg = Modular.args.data;
        return RegularEventFormScreen(
          event: arg is RegularEvent ? arg : null,
        );
      },
    );
    r.child(
      RegularEventDetailRoute.scheme,
      child: (_) => RegularEventDetailScreen(
        eventId: int.parse(Modular.args.params['id'] as String),
      ),
    );
    r.child(
      RegularEventConditionCreateRoute.scheme,
      child: (_) => RegularEventConditionFormScreen(
        eventId: int.parse(Modular.args.params['id'] as String),
      ),
    );
  }
}
