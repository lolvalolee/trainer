import 'package:flutter_modular/flutter_modular.dart';

import '../core_module.dart';
import 'dashboard_routes_config.dart';
import 'screens/dashboard/dashboard_screen.dart';

/// Фіча «головна сторінка»: свій екран, свої маршрути.
///
/// Поки що не оголошує власних binds — вміст додасться разом із фічею.
class DashboardModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void routes(r) {
    r.child(
      DashboardRoute.scheme,
      child: (_) => const DashboardScreen(),
    );
  }
}
