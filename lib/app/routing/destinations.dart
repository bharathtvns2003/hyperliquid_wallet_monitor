import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/config/wallet_config.dart';

final RegExp _segment = RegExp(r'^[0-9A-Za-z]{1,64}$');

// Only our own paths. Schemes, hosts, and `//` are rejected.
String? sanitizeInternalPath(String? raw) {
  if (raw == null || raw.isEmpty || raw.length > 200) return null;
  final Uri uri;
  try {
    uri = Uri.parse(raw);
  } catch (_) {
    return null;
  }
  if (uri.hasScheme || uri.hasAuthority || raw.startsWith('//')) return null;
  final segs = uri.pathSegments;
  if (!uri.path.startsWith('/')) return null;
  if (segs.isEmpty) return AppRoutes.home;
  if (segs.length == 1 && segs[0] == AppRoutes.alertsSegment) {
    return AppRoutes.alerts;
  }
  if (segs.length == 1 && segs[0] == AppRoutes.diagnosticsSegment) {
    return AppRoutes.diagnostics;
  }
  if (segs.length == 1 && segs[0] == AppRoutes.linkErrorSegment) {
    return AppRoutes.linkError;
  }
  if (segs[0] == AppRoutes.walletsSegment &&
      segs.length >= 2 &&
      _segment.hasMatch(segs[1])) {
    final base = AppRoutes.wallet(segs[1]);
    if (segs.length == 2) return base;
    if (segs.length == 3 && segs[2] == AppRoutes.alertSegment) {
      return AppRoutes.walletAlert(segs[1]);
    }
  }
  return null;
}

// Every route but /sign-in and /link-error needs a profile. A signed-out
// visit keeps its (validated) destination in ?from= so sign-in can continue
// there. Bad deep links show /link-error immediately, without signing in.
String? authRedirect({required bool signedIn, required Uri uri}) {
  final atSignIn = uri.path == AppRoutes.signIn;
  if (!signedIn) {
    if (atSignIn) return null;
    if (uri.path == AppRoutes.linkError) return null;
    final from = sanitizeInternalPath(uri.toString());
    if (from == null || from == AppRoutes.home) return AppRoutes.signIn;
    return AppRoutes.signInWithFrom(from);
  }
  if (atSignIn) {
    return sanitizeInternalPath(uri.queryParameters['from']) ?? AppRoutes.home;
  }
  return null;
}

// Paths we reopen after process death. Web uses the browser URL instead.
String? restorablePath(String? raw) {
  final path = sanitizeInternalPath(raw);
  if (path == null || path == AppRoutes.linkError) return null;
  return path;
}

String initialAppLocation({
  required bool isWeb,
  required bool signedIn,
  required String? savedPath,
}) {
  if (isWeb || !signedIn) return AppRoutes.home;
  return restorablePath(savedPath) ?? AppRoutes.home;
}

// walletdemo://wallets/<address> or walletdemo:///wallets/<address>.
// Bad links go to /link-error. Unknown addresses still open the wallet page.
String pathFromAppLink(Uri uri) {
  if (uri.scheme.toLowerCase() != kDeepLinkScheme) return AppRoutes.linkError;
  final List<String> segs;
  if (uri.host.toLowerCase() == AppRoutes.walletsSegment) {
    segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  } else if (uri.host.isEmpty) {
    final all = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (all.isEmpty || all.first != AppRoutes.walletsSegment) {
      return AppRoutes.linkError;
    }
    segs = all.sublist(1);
  } else {
    return AppRoutes.linkError;
  }
  if (segs.length != 1 || !_segment.hasMatch(segs.single)) {
    return AppRoutes.linkError;
  }
  return AppRoutes.wallet(segs.single);
}

// Shows the screen a walletdemo:// link points at, whatever the app is doing.
void openAppLink(Uri uri, {required bool signedIn}) {
  final path = pathFromAppLink(uri);
  if (!signedIn) {
    // Wallet paths stay in ?from= until sign-in. /link-error is public.
    Navigation.pushReplacement(path);
    return;
  }
  if (Navigation.currentPath == path) return;
  // Push so Back returns to the screen the user was on (the watchlist on
  // a cold start, since every route is nested under it).
  Navigation.push(path);
}
