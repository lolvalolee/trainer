import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/user_exercise_repository.dart';
import '../../data/services/user_exercise_api.dart';
import '../core_module.dart';
import '../custom_form_module/custom_form_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import 'cubits/exercises/exercises_cubit.dart';
import 'exercises_routes_config.dart';
import 'screens/exercises/exercise_form_screen.dart';
import 'screens/exercises/exercises_screen.dart';

/// Фіча «вправи»: свій api, репозиторій, кубіт і екран.
///
/// Залежить від [AuthRepository] (з [CoreModule]) — щоб брати `access`-токен
/// для захищеного запиту. [EncryptionKeysModule] імпортовано заради
/// `EncryptionKeysCubit`: його читає іконка ключів у верхній панелі ([AppPage]).
/// [CustomFormModule] — заради `CustomFormsCubit`: у формі вправи ним
/// підставляємо поля вибраної произвольной форми.
class ExercisesModule extends Module {
  @override
  List<Module> get imports => [
        CoreModule(),
        EncryptionKeysModule(),
        CustomFormModule(),
      ];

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
    // Створення — без id у шляху.
    r.child(
      ExerciseFormRoute.createScheme,
      child: (_) => const ExerciseFormScreen(),
    );
    // Редагування — id приходить параметром шляху (рядком).
    r.child(
      ExerciseFormRoute.editScheme,
      child: (_) => ExerciseFormScreen(
        exerciseId: int.parse(Modular.args.params['id'] as String),
      ),
    );
  }
}
