import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/services/habit_api.dart';
import '../core_module.dart';
import 'cubits/habit_detail/habit_detail_cubit.dart';
import 'cubits/habits/habits_cubit.dart';
import 'habits_routes_config.dart';
import 'screens/habit_create/habit_form_screen.dart';
import 'screens/habit_detail/habit_detail_screen.dart';
import 'screens/habits/habits_screen.dart';

/// Фіча «привычки»: свій api, репозиторій, кубіт і екран.
///
/// Залежить від [CoreModule] — заради `AuthRepository` (щоб брати токен).
class HabitsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(HabitApi.new);
    i.addLazySingleton(
      () => HabitRepository(
        api: i<HabitApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => HabitsCubit(repository: i<HabitRepository>()),
    );
    i.addLazySingleton(
      () => HabitDetailCubit(repository: i<HabitRepository>()),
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
  }
}
