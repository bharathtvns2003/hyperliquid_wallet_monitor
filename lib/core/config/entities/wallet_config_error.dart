import 'package:wallet_monitor/core/config/entities/wallet_config_problem.dart';

class WalletConfigError {
  const WalletConfigError(this.problem, {this.label, this.address});
  final WalletConfigProblem problem;
  final String? label;
  final String? address; // shortened
}
