import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import '../training_module/training_module.dart';
import 'dashboard_routes_config.dart';
import 'screens/dashboard/dashboard_screen.dart';

/// Фіча «головна сторінка»: свій екран, свої маршрути.
///
/// Імпортує [TrainingModule], бо показує список тренувань і бере звідти
/// [TrainingCubit]. Так dashboard не володіє чужою логікою — лише споживає її.
class DashboardModule extends Module {
  @override
  List<Module> get imports => [CoreModule(), TrainingModule()];

  @override
  void routes(r) {
    r.child(
      DashboardRoute.scheme,
      child: (_) => const DashboardScreen(),
    );
  }
}

