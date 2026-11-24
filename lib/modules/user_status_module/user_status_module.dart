import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/user_status_repository.dart';
import '../../data/services/user_status_api.dart';
import '../core_module.dart';
import 'cubits/user_status_cubit.dart';
import 'screens/user_status/user_status_form_screen.dart';
import 'screens/user_status/user_status_screen.dart';
import 'user_status_routes_config.dart';

/// The user status feature: its own api, repository, cubit and list screen.
///
/// It depends on [AuthRepository] (from [CoreModule]) for the `access` token.
class UserStatusModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(UserStatusApi.new);
    i.addLazySingleton(
      () => UserStatusRepository(
        api: i<UserStatusApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => UserStatusCubit(repository: i<UserStatusRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      UserStatusListRoute.scheme,
      child: (_) => const UserStatusScreen(),
    );
    r.child(
      UserStatusFormRoute.scheme,
      child: (_) => const UserStatusFormScreen(),
    );
  }
}
