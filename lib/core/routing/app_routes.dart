/// Canonical route paths and builders. Keep protocol strings here — not in widgets.
abstract final class AppRoutes {
  static const home = '/';
  static const signIn = '/sign-in';
  static const linkError = '/link-error';
  static const alerts = '/alerts';
  static const diagnostics = '/diagnostics';

  static const alertsSegment = 'alerts';
  static const diagnosticsSegment = 'diagnostics';
  static const linkErrorSegment = 'link-error';
  static const walletsSegment = 'wallets';
  static const walletPath = 'wallets/:address';
  static const alertSegment = 'alert';

  static String wallet(String address) =>
      '/$walletsSegment/${address.toLowerCase()}';

  static String walletAlert(String address) =>
      '${wallet(address)}/$alertSegment';

  static String signInWithFrom(String from) =>
      Uri(path: signIn, queryParameters: {'from': from}).toString();
}
