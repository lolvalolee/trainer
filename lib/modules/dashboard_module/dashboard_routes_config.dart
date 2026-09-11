import '../routes_interface.dart';

/// Маршрути модуля в одному файлі.
///
/// `scheme` — шлях усередині модуля (так його реєструє `routes`), `path()` —
/// повний шлях із префіксом (так до нього ходять ззовні).
class DashboardRoutesConfig {
  static const String route = '/';
  static const String moduleRoute = '/dashboardModule/';
}

/// Головна сторінка. Сюди веде заставка після ініціалізації.
class DashboardRoute extends RouteDestination {
  static const String scheme = '${DashboardRoutesConfig.route}dashboard';

  @override
  String path() => '${DashboardRoutesConfig.moduleRoute}dashboard';
}
