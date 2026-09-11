import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/user_exercise_repository.dart';
import '../../data/services/user_exercise_api.dart';
import '../core_module.dart';
import 'cubits/exercises/exercises_cubit.dart';
import 'exercises_routes_config.dart';
import 'screens/exercises/exercises_screen.dart';

/// Фіча «вправи»: свій api, репозиторій, кубіт і екран.
///
/// Залежить від [AuthRepository] (з [CoreModule]) — щоб брати `access`-токен
/// для захищеного запиту.
class ExercisesModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(UserExerciseApi.new);
    i.addLazySingleton(
      () => UserExerciseRepository(
        api: i<UserExerciseApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => ExercisesCubit(repository: i<UserExerciseRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      ExercisesListRoute.scheme,
      child: (_) => const ExercisesScreen(),
    );
  }
}
