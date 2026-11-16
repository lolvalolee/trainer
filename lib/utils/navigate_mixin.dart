import 'package:flutter_modular/flutter_modular.dart';

import '../modules/routes_interface.dart';

/// Полный путь текущего экрана (`null` — роутер ещё не построил стек).
///
/// Единственный способ узнать «где мы» для всего приложения: и
/// [NavigateMixin], и корень (`App`, уход на экран входа) спрашивают здесь.
/// Раньше корень читал `routerDelegate.currentConfiguration`, а миксин — сырой
/// `navigateHistory`; два источника могли разойтись в один момент времени.
String? currentRoutePath() {
  final history = Modular.to.navigateHistory;
  if (history.isEmpty) return null;
  // `uri` — полный путь (`/loginModule/login`); `name` — только схема.
  final uri = history.last.uri;
  return uri.path.isEmpty ? null : uri.path;
}

/// Навігація обʼєктами [RouteDestination], а не рядками шляхів.
///
/// Рядок `'/tasks/detail'` компілятор не перевіряє: одруківка виявиться лише
/// в рантаймі, на живому пристрої. Обʼєкт маршруту носить шлях і аргументи
/// разом, тож вони не розʼїжджаються.
///
/// Підключається так: `class X with NavigateMixin`.
mixin NavigateMixin {
  /// true, якщо ми вже на цьому екрані. Історія порожня на холодному старті,
  /// тому [currentRoutePath] повертає `null` — і це не «вже тут».
  bool _alreadyThere(String path) => currentRoutePath() == path;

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
