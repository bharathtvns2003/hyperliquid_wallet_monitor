import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/alert_form/alert_rule_form_bloc.dart';
import '../bloc/alerts/alerts_bloc.dart';
import '../config/wallets.dart';
import '../core/format.dart';
import 'message_screen.dart';
import 'session_gate.dart';

class AlertSettingsScreen extends StatelessWidget {
  const AlertSettingsScreen({super.key, required this.rawAddress});

  /// Untrusted path parameter.
  final String rawAddress;

  @override
  Widget build(BuildContext context) {
    final wallet = context.read<WalletRegistry>().byAddress(rawAddress);
    if (wallet == null) {
      return const MessageScreen(
        title: 'Unknown wallet',
        message: 'This wallet is not in the current configuration.',
      );
    }
    return SessionGate(
      builder: (context, session) => BlocProvider(
        key: ObjectKey(session),
        create: (_) => AlertRuleFormBloc(
          alerts: context.read<AlertsBloc>(),
          address: wallet.address,
        ),
        child: _AlertForm(wallet: wallet),
      ),
    );
  }
}

class _AlertForm extends StatefulWidget {
  const _AlertForm({required this.wallet});
  final WalletInfo wallet;

  @override
  State<_AlertForm> createState() => _AlertFormState();
}

class _AlertFormState extends State<_AlertForm> {
  late final TextEditingController _ctl = TextEditingController(
    text: context.read<AlertRuleFormBloc>().state.input,
  );

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AlertRuleFormBloc>();
    void save() => bloc.add(const AlertRuleSubmitted());
    return BlocListener<AlertRuleFormBloc, AlertRuleFormState>(
      listenWhen: (a, b) =>
          b.status == FormStatus.saved && a.status != b.status,
      listener: (context, state) {
        FocusScope.of(context).unfocus();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.enabled
                  ? 'Alert saved for ${widget.wallet.label}'
                  : 'Alert saved (disabled)',
            ),
          ),
        );
      },
      child: Scaffold(
        appBar: AppBar(title: Text('Alert · ${widget.wallet.label}')),
        body: SafeArea(
          child: BlocBuilder<AlertRuleFormBloc, AlertRuleFormState>(
            builder: (context, state) {
              final preview = state.preview;
              return ListView(
                padding: const EdgeInsets.all(16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enabled'),
                    value: state.enabled,
                    onChanged: (v) => bloc.add(AlertRuleEnabledChanged(v)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _ctl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,$]')),
                      LengthLimitingTextInputFormatter(20),
                    ],
                    onChanged: (v) => bloc.add(AlertRuleInputChanged(v)),
                    onSubmitted: (_) => save(),
                    decoration: InputDecoration(
                      labelText: 'Minimum trade value (USD)',
                      prefixText: r'$ ',
                      border: const OutlineInputBorder(),
                      errorText: state.error,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    preview != null
                        ? 'Alert when ${widget.wallet.label} executes a trade '
                              'worth at least ${formatUsd(preview)}.'
                        : 'Enter a threshold greater than zero.',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Applies to new live fills while the app is open. '
                    'History, reconnect snapshots, recovered fills and trades '
                    'from before the rule was enabled are not alerted.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: state.status == FormStatus.saving ? null : save,
                    child: const Text('Save'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
