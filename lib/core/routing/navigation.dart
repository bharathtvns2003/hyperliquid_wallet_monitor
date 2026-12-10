import 'package:go_router/go_router.dart';

/// App-wide router facade. Call [attach] once from the composition root.
abstract final class Navigation {
  static GoRouter? _router;

  static void attach(GoRouter router) {
    _router = router;
  }

  static void detach() {
    _router = null;
  }

  static GoRouter get _requireRouter {
    final router = _router;
    assert(router != null, 'Navigation.attach must run before navigating');
    return router!;
  }

  /// Push on top of the stack. Back returns to the previous screen.
  static Future<T?> push<T extends Object?>(String location, {Object? extra}) =>
      _requireRouter.push<T>(location, extra: extra);

  /// Show [location], going back to it if it is already in the stack, so
  /// tapping alerts cannot pile up copies of the same page.
  static void open(String location) {
    final router = _requireRouter;
    final matches = router.routerDelegate.currentConfiguration.matches;
    final at = matches.lastIndexWhere((m) => m.matchedLocation == location);
    if (at < 0) {
      router.push<void>(location);
      return;
    }
    for (var above = matches.length - 1 - at; above > 0; above--) {
      router.pop();
    }
  }

  /// Jump to [location] without keeping the current route under it
  /// (watchlist, clean sign-in). Uses GoRouter `go` under the hood.
  static void pushReplacement(String location, {Object? extra}) =>
      _requireRouter.go(location, extra: extra);

  static void pop<T extends Object?>([T? result]) => _requireRouter.pop(result);

  static String get currentPath => topPath(_requireRouter);

  /// Path of the screen on top. The configuration's own `uri` stays on the
  /// route underneath after a [push].
  static String topPath(GoRouter router) {
    final config = router.routerDelegate.currentConfiguration;
    return config.isEmpty ? config.uri.path : config.last.matchedLocation;
  }
}
