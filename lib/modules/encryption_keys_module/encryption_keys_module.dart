import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import 'encryption_keys_routes_config.dart';
import 'screens/encryption_key_form/encryption_key_form_screen.dart';
import 'screens/encryption_keys/encryption_keys_screen.dart';

/// The "encryption keys" feature: the screen and the form.
///
/// The api, the repository and [EncryptionKeysCubit] live in [CoreModule]: the
/// key list is loaded at app start-up and is needed by the encrypted field and
/// by the lock icon in the app bar as well.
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
