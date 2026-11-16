import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/point_type_repository.dart';
import '../../data/services/point_type_api.dart';
import '../core_module.dart';
import 'cubits/point_type_cubit.dart';
import 'screens/point_type/point_type_form_screen.dart';
import 'screens/point_type/point_type_screen.dart';
import 'point_type_routes_config.dart';

/// Фіча «типи нагород»: свій api, репозиторій, кубіт і екран-список.
///
/// Залежить від [AuthRepository] (з [CoreModule]) — щоб брати `access`-токен.
class PointTypeModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(PointTypeApi.new);
    i.addLazySingleton(
      () => PointTypeRepository(
        api: i<PointTypeApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => PointTypeCubit(repository: i<PointTypeRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      PointTypeListRoute.scheme,
      child: (_) => const PointTypeScreen(),
    );
    r.child(
      PointTypeFormRoute.createScheme,
      child: (_) => const PointTypeFormScreen(),
    );
    r.child(
      PointTypeFormRoute.editScheme,
      child: (context) => PointTypeFormScreen(
        pointTypeId: int.tryParse(Modular.args.params['id']?.toString() ?? ''),
      ),
    );
  }
}
