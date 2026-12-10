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

  /// Jump to [location] without keeping the current route under it
  /// (watchlist, clean sign-in). Uses GoRouter `go` under the hood.
  static void pushReplacement(String location, {Object? extra}) =>
      _requireRouter.go(location, extra: extra);

  static void pop<T extends Object?>([T? result]) => _requireRouter.pop(result);

  static String get currentPath =>
      _requireRouter.routerDelegate.currentConfiguration.uri.path;
}
