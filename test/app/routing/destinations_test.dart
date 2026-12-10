import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/app/routing/destinations.dart';

const a = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

void main() {
  test('app links map to wallet paths', () {
    expect(
      pathFromAppLink(Uri.parse('walletdemo://wallets/$a')),
      '/wallets/$a',
    );
    expect(
      pathFromAppLink(Uri.parse('walletdemo:///wallets/$a')),
      '/wallets/$a',
    );
    expect(
      pathFromAppLink(Uri.parse('WALLETDEMO://wallets/${a.toUpperCase()}')),
      '/wallets/${a.toLowerCase()}',
    );
  });

  test('malformed or foreign links map to the error page', () {
    for (final link in [
      'https://evil.example/wallets/$a',
      'walletdemo://evil.example/$a',
      'walletdemo://wallets/',
      'walletdemo://wallets/$a/extra',
      'walletdemo://wallets/%3Cscript%3E',
      'javascript:alert(1)',
    ]) {
      expect(pathFromAppLink(Uri.parse(link)), '/link-error', reason: link);
    }
  });

  group('authRedirect', () {
    String? signedOut(String path) =>
        authRedirect(signedIn: false, uri: Uri.parse(path));
    String? signedIn(String path) =>
        authRedirect(signedIn: true, uri: Uri.parse(path));

    test('signed out: every page except sign-in and link-error is guarded', () {
      expect(signedOut('/'), '/sign-in');
      expect(signedOut('/sign-in'), isNull);
      expect(signedOut('/link-error'), isNull);
      expect(
        Uri.parse(signedOut('/wallets/$a')!).queryParameters['from'],
        '/wallets/$a',
      );
      expect(
        Uri.parse(signedOut('/alerts')!).queryParameters['from'],
        '/alerts',
      );
    });

    test('signed out: unknown paths are not kept as destinations', () {
      expect(signedOut('/nowhere'), '/sign-in');
    });

    test('signing in continues to the kept destination', () {
      expect(signedIn('/sign-in?from=%2Fwallets%2F$a'), '/wallets/$a');
      expect(signedIn('/sign-in'), '/');
      expect(signedIn('/wallets/$a'), isNull);
    });

    test('a forged destination cannot redirect outside the app', () {
      expect(signedIn('/sign-in?from=https%3A%2F%2Fevil.example'), '/');
      expect(signedIn('/sign-in?from=%2F%2Fevil.example'), '/');
      expect(signedIn('/sign-in?from=%2Fsign-in'), '/');
    });
  });

  test('post-sign-in destinations must be internal', () {
    expect(sanitizeInternalPath('/wallets/$a'), '/wallets/$a');
    expect(sanitizeInternalPath('/wallets/$a/alert'), '/wallets/$a/alert');
    expect(sanitizeInternalPath('/alerts'), '/alerts');
    expect(sanitizeInternalPath('//evil.example'), isNull);
    expect(sanitizeInternalPath('https://evil.example/'), isNull);
    expect(sanitizeInternalPath('/sign-in'), isNull);
    expect(sanitizeInternalPath('/unknown'), isNull);
    expect(sanitizeInternalPath('wallets/$a'), isNull);
  });

  test('restorable paths skip link-error and foreign URLs', () {
    expect(restorablePath('/wallets/$a'), '/wallets/$a');
    expect(restorablePath('/alerts'), '/alerts');
    expect(restorablePath('/'), '/');
    expect(restorablePath('/link-error'), isNull);
    expect(restorablePath('/sign-in'), isNull);
    expect(restorablePath('https://evil.example/'), isNull);
  });

  test('mobile relaunch restores the last path only when signed in', () {
    expect(
      initialAppLocation(
        isWeb: false,
        signedIn: true,
        savedPath: '/wallets/$a',
      ),
      '/wallets/$a',
    );
    expect(
      initialAppLocation(
        isWeb: false,
        signedIn: false,
        savedPath: '/wallets/$a',
      ),
      '/',
    );
    expect(
      initialAppLocation(isWeb: true, signedIn: true, savedPath: '/wallets/$a'),
      '/',
    );
    expect(
      initialAppLocation(
        isWeb: false,
        signedIn: true,
        savedPath: '/link-error',
      ),
      '/',
    );
  });

  test('a signed-out bad deep link maps straight to the public error page', () {
    final path = pathFromAppLink(Uri.parse('walletdemo://nope'));
    expect(path, '/link-error');
    expect(authRedirect(signedIn: false, uri: Uri.parse(path)), isNull);
  });
}
