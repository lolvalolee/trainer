import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/custom_form_repository.dart';
import '../../data/services/custom_form_api.dart';
import '../core_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import 'cubits/custom_forms/custom_forms_cubit.dart';
import 'custom_form_routes_config.dart';
import 'screens/custom_form_create/custom_form_create_screen.dart';
import 'screens/custom_forms/custom_forms_screen.dart';

/// Фіча «произвольные форми»: свій api, репозиторій, кубіт і екрани.
///
/// Залежить від [AuthRepository] (з [CoreModule]) — щоб брати `access`-токен,
/// і від [EncryptionKeysModule] — заради `EncryptionKeysCubit` (вибір ключів
/// шифрування у формі).
class CustomFormModule extends Module {
  @override
  List<Module> get imports => [CoreModule(), EncryptionKeysModule()];

  @override
  void binds(i) {
    i.addLazySingleton(CustomFormApi.new);
    i.addLazySingleton(
      () => CustomFormRepository(
        api: i<CustomFormApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => CustomFormsCubit(repository: i<CustomFormRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      CustomFormsListRoute.scheme,
      child: (_) => const CustomFormsScreen(),
    );
    r.child(
      CustomFormCreateRoute.scheme,
      child: (_) => const CustomFormCreateScreen(),
    );
  }
}
