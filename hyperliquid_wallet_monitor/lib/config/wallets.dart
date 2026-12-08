import '../core/address.dart';
import 'wallet_config.dart';

class WalletInfo {
  const WalletInfo({required this.label, required this.address});

  final String label;

  /// Lowercase 0x-prefixed address.
  final String address;
}

class WalletRegistry {
  WalletRegistry._(this.wallets, this.configErrors);

  /// Validates the raw configuration. Invalid, duplicate, and excess entries
  /// are dropped and described in [configErrors].
  factory WalletRegistry.fromConfig(
    List<({String label, String address})> raw,
  ) {
    final wallets = <WalletInfo>[];
    final errors = <String>[];
    final seen = <String>{};
    for (final entry in raw) {
      final address = normalizeAddress(entry.address);
      final label = entry.label.trim();
      if (address == null) {
        errors.add('Invalid address for "${entry.label}"');
        continue;
      }
      if (!seen.add(address)) {
        errors.add('Duplicate address ${shortenAddress(address)}');
        continue;
      }
      if (wallets.length >= kMaxWallets) {
        errors.add(
          'Only $kMaxWallets wallets are monitored; '
          '${shortenAddress(address)} ignored',
        );
        continue;
      }
      wallets.add(
        WalletInfo(
          label: label.isEmpty ? shortenAddress(address) : label,
          address: address,
        ),
      );
    }
    return WalletRegistry._(
      List.unmodifiable(wallets),
      List.unmodifiable(errors),
    );
  }

  final List<WalletInfo> wallets;
  final List<String> configErrors;

  WalletInfo? byAddress(String? address) {
    final normalized = normalizeAddress(address);
    if (normalized == null) return null;
    for (final w in wallets) {
      if (w.address == normalized) return w;
    }
    return null;
  }
}
