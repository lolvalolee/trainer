import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import 'screens/settings/settings_screen.dart';
import 'settings_routes_config.dart';

/// Модуль на один екран — і це нормально.
///
/// Він не оголошує власних binds: усе, що йому треба ([SettingsCubit]), уже
/// живе в [CoreModule], бо тему й мову споживає весь застосунок.
class SettingsModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void routes(r) {
    r.child(SettingsRoute.scheme, child: (_) => const SettingsScreen());
  }
}
