import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/regular_event_repository.dart';
import '../../data/repositories/training_repository.dart';
import '../../data/services/condition_api.dart';
import '../../data/services/handler_api.dart';
import '../../data/services/regular_event_api.dart';
import '../../data/services/training_api.dart';
import '../core_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import '../exercises_module/exercises_module.dart';
import 'cubits/regular_events/regular_events_cubit.dart';
import 'cubits/training/training_cubit.dart';
import 'cubits/training/training_detail_cubit.dart';
import 'screens/training_create/training_create_screen.dart';
import 'screens/training_detail/training_detail_screen.dart';
import 'screens/trainings_list/trainings_list_screen.dart';
import 'training_routes_config.dart';

/// The trainings feature.
///
/// Declares the api, the repository and the cubits. The list cubit lives here
/// and is used by other screens (the dashboard); the details cubit serves its own
/// screen, [TrainingDetailScreen]. [EncryptionKeysModule] is imported for
/// `EncryptionKeysCubit`, which the keys icon in the app bar reads ([AppPage]).
/// [ExercisesModule] is imported for `ExercisesCubit`: the training form uses it
/// to pick an exercise to add.
class TrainingModule extends Module {
  @override
  List<Module> get imports => [
        CoreModule(),
        EncryptionKeysModule(),
        ExercisesModule(),
      ];

  @override
  void binds(i) {
    i.addLazySingleton(TrainingApi.new);
    i.addLazySingleton(
      () => TrainingRepository(
        api: i<TrainingApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => TrainingCubit(repository: i<TrainingRepository>()),
    );
    i.addLazySingleton(
      () => TrainingDetailCubit(repository: i<TrainingRepository>()),
    );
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
    i.addLazySingleton(
      () => RegularEventsCubit(repository: i<RegularEventRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      TrainingDetailRoute.scheme,
      child: (context) => TrainingDetailScreen(
        trainingId: int.parse(Modular.args.params['id'] as String),
      ),
    );
    r.child(
      TrainingCreateRoute.scheme,
      child: (_) => const TrainingCreateScreen(),
    );
    r.child(
      TrainingListRoute.scheme,
      child: (_) => const TrainingsListScreen(),
    );
  }
}


