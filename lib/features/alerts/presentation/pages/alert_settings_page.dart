import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/widgets/message_page.dart';
import 'package:wallet_monitor/features/alerts/data/repositories/alerts_repository.dart';
import 'package:wallet_monitor/features/alerts/presentation/alerts_text.dart';
import 'package:wallet_monitor/features/alerts/presentation/bloc/alert_form/alert_rule_form_bloc.dart';
import 'package:wallet_monitor/features/alerts/presentation/widgets/alert_rule_form.dart';

class AlertSettingsPage extends StatelessWidget {
  const AlertSettingsPage({super.key, required this.rawAddress});

  final String rawAddress;

  @override
  Widget build(BuildContext context) {
    final wallet = context.read<WalletRegistry>().byAddress(rawAddress);
    if (wallet == null) {
      return MessagePage(
        title: context.coreText.common.unknownWallet,
        message: context.alertsText.settings.walletNotConfigured,
      );
    }
    return BlocProvider(
      create: (_) => AlertRuleFormBloc(
        repository: context.read<AlertsRepository>(),
        address: wallet.address,
      ),
      child: AlertRuleForm(wallet: wallet),
    );
  }
}
