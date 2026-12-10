import 'package:wallet_monitor/core/config/entities/wallet_config_error.dart';
import 'package:wallet_monitor/core/config/entities/wallet_config_problem.dart';
import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/config/wallet_config.dart';
import 'package:wallet_monitor/core/utils/address.dart';

class WalletRegistry {
  WalletRegistry._(this.wallets, this.configErrors);

  // bad, duplicate, and extra entries land in configErrors
  factory WalletRegistry.fromConfig(
    List<({String label, String address})> raw,
  ) {
    final wallets = <WalletInfo>[];
    final errors = <WalletConfigError>[];
    final seen = <String>{};
    for (final entry in raw) {
      final address = normalizeAddress(entry.address);
      final label = entry.label.trim();
      if (address == null) {
        errors.add(
          WalletConfigError(
            WalletConfigProblem.invalidAddress,
            label: entry.label,
          ),
        );
        continue;
      }
      if (!seen.add(address)) {
        errors.add(
          WalletConfigError(
            WalletConfigProblem.duplicateAddress,
            address: shortenAddress(address),
          ),
        );
        continue;
      }
      if (wallets.length >= kMaxWallets) {
        errors.add(
          WalletConfigError(
            WalletConfigProblem.tooManyWallets,
            address: shortenAddress(address),
          ),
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
  final List<WalletConfigError> configErrors;

  WalletInfo? byAddress(String? address) {
    final normalized = normalizeAddress(address);
    if (normalized == null) return null;
    for (final w in wallets) {
      if (w.address == normalized) return w;
    }
    return null;
  }
}
