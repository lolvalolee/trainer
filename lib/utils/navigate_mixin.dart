import 'package:flutter_modular/flutter_modular.dart';

import '../modules/routes_interface.dart';

/// Навігація обʼєктами [RouteDestination], а не рядками шляхів.
///
/// Рядок `'/tasks/detail'` компілятор не перевіряє: одруківка виявиться лише
/// в рантаймі, на живому пристрої. Обʼєкт маршруту носить шлях і аргументи
/// разом, тож вони не розʼїжджаються.
///
/// Підключається так: `class X with NavigateMixin`.
mixin NavigateMixin {
  /// true, якщо ми вже на цьому екрані. Історія порожня на холодному старті,
  /// тому читаємо її обережно — `last` на порожньому списку кине помилку
  /// всередині async-розриву й тихо підвісить виклик.
  bool _alreadyThere(String path) {
    final history = Modular.to.navigateHistory;
    return history.isNotEmpty && history.last.name == path;
  }

  /// Кладе екран поверх поточного; кнопка «назад» повертає.
  Future<void> navigatePush(RouteDestination route) async {
    if (_alreadyThere(route.path())) return;
    await Modular.to.pushNamed(route.path(), arguments: route.args());
  }

  /// Замінює весь стек. Єдиний спосіб піти із заставки:
  /// `pushReplacementNamed` не вміє замінити кореневий маршрут і мовчки нічого
  /// не робить.
  void navigateReplaceAll(RouteDestination route) {
    if (_alreadyThere(route.path())) return;
    Modular.to.navigate(route.path(), arguments: route.args());
  }

  void navigatePop<T>([T? result]) {
    if (Modular.to.canPop()) Modular.to.pop(result);
  }
}
