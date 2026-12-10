import 'package:wallet_monitor/core/config/entities/wallet_config_error.dart';
import 'package:wallet_monitor/core/config/entities/wallet_config_problem.dart';
import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';
import 'package:wallet_monitor/core/config/wallet_config.dart';

class CoreWalletConfigText {
  CoreWalletConfigText.fromJson(Json json)
    : _invalidAddress = json.text('invalidAddress'),
      _duplicateAddress = json.text('duplicateAddress'),
      _tooManyWallets = json.text('tooManyWallets');

  final String _invalidAddress;
  final String _duplicateAddress;
  final String _tooManyWallets;

  String invalidAddress({required String label}) =>
      _invalidAddress.fill({'label': label});

  String duplicateAddress({required String address}) =>
      _duplicateAddress.fill({'address': address});

  String tooManyWallets({required int max, required String address}) =>
      _tooManyWallets.fill({'max': max, 'address': address});

  String of(WalletConfigError e) => switch (e.problem) {
    WalletConfigProblem.invalidAddress => invalidAddress(label: e.label ?? ''),
    WalletConfigProblem.duplicateAddress => duplicateAddress(
      address: e.address ?? '',
    ),
    WalletConfigProblem.tooManyWallets => tooManyWallets(
      max: kMaxWallets,
      address: e.address ?? '',
    ),
  };
}
