import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import '../private_settings_module/private_settings_module.dart';
import 'screens/profile_edit/profile_edit_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'settings_routes_config.dart';

/// Модуль на один екран — і це нормально.
///
/// Власних binds не оголошує: усе, що йому треба ([SettingsCubit]), уже живе
/// в [CoreModule], бо тему й мову споживає весь застосунок.
/// [EncryptionKeysModule] імпортовано заради `EncryptionKeysCubit` — його
/// читає іконка ключів у панелі ([AppPage]). [PrivateSettingsModule] —
/// заради `PrivateSettingsCubit`, який використовує таб приватних налаштувань.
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
