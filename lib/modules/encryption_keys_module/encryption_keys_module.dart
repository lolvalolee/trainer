import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/encryption_key_repository.dart';
import '../../data/services/encryption_key_api.dart';
import '../core_module.dart';
import 'cubits/encryption_keys_cubit.dart';
import 'encryption_keys_routes_config.dart';
import 'screens/encryption_key_form/encryption_key_form_screen.dart';
import 'screens/encryption_keys/encryption_keys_screen.dart';

/// Фіча «ключі шифрування»: свій api, репозиторій, кубіт і екран.
///
/// Залежить від [AuthRepository] (з [CoreModule]) — щоб брати `access`-токен
/// для захищених запитів.
class EncryptionKeysModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(EncryptionKeyApi.new);
    i.addLazySingleton(
      () => EncryptionKeyRepository(
        api: i<EncryptionKeyApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => EncryptionKeysCubit(repository: i<EncryptionKeyRepository>()),
    );
  }

  @override
  void routes(r) {
    r.child(
      EncryptionKeysListRoute.scheme,
      child: (_) => const EncryptionKeysScreen(),
    );
    r.child(
      EncryptionKeyFormRoute.scheme,
      child: (_) => const EncryptionKeyFormScreen(),
    );
  }
}
