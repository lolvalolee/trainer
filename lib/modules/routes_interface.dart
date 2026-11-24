/// One destination in the route graph.
///
/// A screen is reached through a subclass of this class, not through a bare
/// string: the path and the arguments it needs travel together and cannot drift
/// apart.
abstract class RouteDestination {
  /// The full path, module prefix included. This is what `Modular.to` gets.
  String path();

  /// What the screen expects to receive. `null` when it needs nothing.
  Object? args() => null;
}
