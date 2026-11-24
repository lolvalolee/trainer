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

/// The "exercises" feature: its own api, repository, cubit and screen.
///
/// It depends on [AuthRepository] (from [CoreModule]) — to take the `access`
/// token for a protected request. [EncryptionKeysModule] is imported for
/// `EncryptionKeysCubit`: the keys icon in the app bar ([AppPage]) reads it.
/// [CustomFormModule] — for `CustomFormsCubit`: the exercise form uses it to
/// pull in the fields of the chosen custom form.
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
    // Creating — no id in the path.
    r.child(
      ExerciseFormRoute.createScheme,
      child: (_) => const ExerciseFormScreen(),
    );
    // Editing — the id arrives as a path parameter (a string).
    r.child(
      ExerciseFormRoute.editScheme,
      child: (_) => ExerciseFormScreen(
        exerciseId: int.parse(Modular.args.params['id'] as String),
      ),
    );
  }
}
