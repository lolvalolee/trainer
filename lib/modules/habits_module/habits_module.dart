import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/content_type_repository.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/services/condition_api.dart';
import '../../data/services/habit_api.dart';
import '../../data/services/handler_api.dart';
import '../core_module.dart';
import 'cubits/habit_detail/habit_detail_cubit.dart';
import 'cubits/habits/habits_cubit.dart';
import 'habits_routes_config.dart';
import 'screens/condition_create/condition_form_screen.dart';
import 'screens/habit_create/habit_form_screen.dart';
import 'screens/habit_detail/habit_detail_screen.dart';
import 'screens/habits/habits_screen.dart';

/// The habits feature: its own api, repository, cubits and screens.
///
/// It depends on [CoreModule] for `AuthRepository` (the token) and
/// `ContentTypeRepository` (the habit's `content_type` for the conditions).
class HabitsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(HabitApi.new);
    i.addLazySingleton(ConditionApi.new);
    i.addLazySingleton(HandlerApi.new);
    i.addLazySingleton(
      () => HabitRepository(
        api: i<HabitApi>(),
        conditionApi: i<ConditionApi>(),
        handlerApi: i<HandlerApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => HabitsCubit(repository: i<HabitRepository>()),
    );
    i.addLazySingleton(
      () => HabitDetailCubit(
        repository: i<HabitRepository>(),
        contentTypes: i<ContentTypeRepository>(),
      ),
    );
  }

  @override
  void routes(r) {
    r.child(
      HabitsListRoute.scheme,
      child: (_) => const HabitsScreen(),
    );
    r.child(
      HabitCreateRoute.scheme,
      child: (_) => const HabitFormScreen(),
    );
    r.child(
      HabitDetailRoute.scheme,
      child: (context) => HabitDetailScreen(
        habitId: int.parse(Modular.args.params['id'] as String),
      ),
    );
    r.child(
      ConditionCreateRoute.scheme,
      child: (context) => ConditionFormScreen(
        habitId: int.parse(Modular.args.params['id'] as String),
      ),
    );
  }
}
