import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/condition_repository.dart';
import '../../data/services/condition_api.dart';
import '../core_module.dart';
import 'conditions_routes_config.dart';
import 'cubits/conditions_cubit.dart';
import 'screens/conditions/conditions_screen.dart';

/// The conditions feature: its own api, repository, cubit and overview screen.
///
/// It depends on [AuthRepository] (from [CoreModule]) for the `access` token.
class ConditionsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(ConditionApi.new);
    i.addLazySingleton(
      () => ConditionRepository(
        api: i<ConditionApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => ConditionsCubit(repository: i<ConditionRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      ConditionsListRoute.scheme,
      child: (_) => const ConditionsScreen(),
    );
  }
}
