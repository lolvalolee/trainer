import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import 'encryption_keys_routes_config.dart';
import 'screens/encryption_key_form/encryption_key_form_screen.dart';
import 'screens/encryption_keys/encryption_keys_screen.dart';

/// Фіча «ключі шифрування»: екран і форма.
///
/// Api, репозиторій і [EncryptionKeysCubit] живуть у [CoreModule]: список
/// ключів вантажиться на старті застосунку й потрібен ще й шифрованому полю
/// та іконці замка в панелі.
class EncryptionKeysModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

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
