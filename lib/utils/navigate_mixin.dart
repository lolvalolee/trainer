import 'package:flutter_modular/flutter_modular.dart';

import '../modules/routes_interface.dart';

/// The full path of the current screen (`null` — the router has not built the
/// stack yet).
///
/// The only way to know "where we are" for the whole app: both
/// [NavigateMixin] and the root (`App`, leaving for the login screen) ask here.
/// The root used to read `routerDelegate.currentConfiguration` while the mixin
/// read the raw `navigateHistory`; the two sources could disagree at a given
/// moment.
String? currentRoutePath() {
  final history = Modular.to.navigateHistory;
  if (history.isEmpty) return null;
  // `uri` is the full path (`/loginModule/login`); `name` is the scheme only.
  final uri = history.last.uri;
  return uri.path.isEmpty ? null : uri.path;
}

/// Navigation with [RouteDestination] objects rather than path strings.
///
/// The compiler does not check the string `'/tasks/detail'`: a typo shows up at
/// runtime only, on a live device. A route object carries the path and the
/// arguments together, so they do not drift apart.
///
/// Attach it like this: `class X with NavigateMixin`.
mixin NavigateMixin {
  /// `true` when we are already on this screen. The history is empty on a cold
  /// start, so [currentRoutePath] returns `null` — and that is not "already
  /// here".
  bool _alreadyThere(String path) => currentRoutePath() == path;

  /// Puts the screen on top of the current one; the back button returns.
  Future<void> navigatePush(RouteDestination route) async {
    if (_alreadyThere(route.path())) return;
    await Modular.to.pushNamed(route.path(), arguments: route.args());
  }

  /// Replaces the whole stack. The only way to leave the splash:
  /// `pushReplacementNamed` cannot replace the root route and silently does
  /// nothing.
  void navigateReplaceAll(RouteDestination route) {
    if (_alreadyThere(route.path())) return;
    Modular.to.navigate(route.path(), arguments: route.args());
  }

  void navigatePop<T>([T? result]) {
    if (Modular.to.canPop()) Modular.to.pop(result);
  }
}
