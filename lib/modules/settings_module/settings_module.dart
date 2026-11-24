import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import '../private_settings_module/private_settings_module.dart';
import 'screens/profile_edit/profile_edit_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'settings_routes_config.dart';

/// A module for one screen — and that is fine.
///
/// It declares no binds of its own: everything it needs ([SettingsCubit])
/// already lives in [CoreModule], because the whole app consumes the theme and
/// the language. [EncryptionKeysModule] is imported for
/// `EncryptionKeysCubit` — the key icon in the app bar ([AppPage]) reads it.
/// [PrivateSettingsModule] is imported for `PrivateSettingsCubit`, which the
/// private settings tab uses.
class SettingsModule extends Module {
  @override
  List<Module> get imports => [
        CoreModule(),
        EncryptionKeysModule(),
        PrivateSettingsModule(),
      ];

  @override
  void routes(r) {
    r.child(SettingsRoute.scheme, child: (_) => const SettingsScreen());
    r.child(ProfileEditRoute.scheme, child: (_) => const ProfileEditScreen());
  }
}
