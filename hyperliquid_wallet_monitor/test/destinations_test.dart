import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_monitor/routing/destinations.dart';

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
}
