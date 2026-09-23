import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import '../custom_form_module/custom_form_module.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import '../training_module/training_module.dart';
import 'dashboard_routes_config.dart';
import 'screens/dashboard/dashboard_screen.dart';

/// Фіча «головна сторінка»: свій екран, свої маршрути.
///
/// Імпортує [TrainingModule], бо показує список тренувань і бере звідти
/// [TrainingCubit]. Так dashboard не володіє чужою логікою — лише споживає її.
/// [EncryptionKeysModule] імпортовано заради `EncryptionKeysCubit`: dashboard
/// вантажить ключі на старті, а іконка в панелі показує їхній стан.
/// [CustomFormModule] — заради `CustomFormsCubit`, який теж вантажиться одразу
/// після входу.
class DashboardModule extends Module {
  @override
  List<Module> get imports => [
        CoreModule(),
        TrainingModule(),
        EncryptionKeysModule(),
        CustomFormModule(),
      ];

  @override
  void routes(r) {
    r.child(
      DashboardRoute.scheme,
      child: (_) => const DashboardScreen(),
    );
  }
}

