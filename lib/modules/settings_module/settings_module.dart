import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import 'screens/settings/settings_screen.dart';
import 'settings_routes_config.dart';

/// Модуль на один екран — і це нормально.
///
/// Власних binds не оголошує: усе, що йому треба ([SettingsCubit]), уже живе
/// в [CoreModule], бо тему й мову споживає весь застосунок.
/// [EncryptionKeysModule] імпортовано заради `EncryptionKeysCubit` — його
/// читає іконка ключів у панелі ([AppPage]).
class SettingsModule extends Module {
  @override
  List<Module> get imports => [CoreModule(), EncryptionKeysModule()];

  @override
  void routes(r) {
    r.child(SettingsRoute.scheme, child: (_) => const SettingsScreen());
  }
}
