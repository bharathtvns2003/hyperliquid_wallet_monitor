import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/widgets/content_width.dart';
import 'package:wallet_monitor/features/alerts/presentation/alerts_text.dart';
import 'package:wallet_monitor/features/alerts/presentation/bloc/alert_form/alert_rule_form_bloc.dart';

// The threshold form for one wallet. Saving shows a snackbar.
class AlertRuleForm extends StatefulWidget {
  const AlertRuleForm({super.key, required this.wallet});
  final WalletInfo wallet;

  @override
  State<AlertRuleForm> createState() => _AlertRuleFormState();
}

class _AlertRuleFormState extends State<AlertRuleForm> {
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
    final colors = HlColors.of(context);
    final textTheme = Theme.of(context).textTheme;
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
                  ? context.alertsText.settings.savedFor(
                      label: widget.wallet.label,
                    )
                  : context.alertsText.settings.savedDisabled,
            ),
          ),
        );
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            context.alertsText.settings.title(label: widget.wallet.label),
          ),
        ),
        body: SafeArea(
          child: ContentWidth(
            maxWidth: ContentWidth.narrow,
            padding: const EdgeInsets.all(16),
            child: BlocBuilder<AlertRuleFormBloc, AlertRuleFormState>(
              // Form fields all drive the same surface (preview / errors).
              buildWhen: (a, b) =>
                  a.input != b.input ||
                  a.enabled != b.enabled ||
                  a.error != b.error ||
                  a.status != b.status,
              builder: (context, state) {
                final preview = state.preview;
                final enabled = state.enabled;
                return ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.borderMuted),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            context.alertsText.settings.enabled,
                            style: textTheme.titleSmall,
                          ),
                          value: enabled,
                          onChanged: (v) =>
                              bloc.add(AlertRuleEnabledChanged(v)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _ctl,
                      enabled: enabled,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,$]')),
                        LengthLimitingTextInputFormatter(20),
                      ],
                      onChanged: (v) => bloc.add(AlertRuleInputChanged(v)),
                      onSubmitted: (_) {
                        if (enabled) save();
                      },
                      decoration: InputDecoration(
                        labelText: context.alertsText.settings.thresholdLabel,
                        prefixText: context.alertsText.settings.thresholdPrefix,
                        border: const OutlineInputBorder(),
                        errorText: switch ((state.error, state.status)) {
                          (final ThresholdError e, _) =>
                            context.alertsText.validation.of(e),
                          (_, FormStatus.saveFailed) =>
                            context.alertsText.validation.couldNotSave,
                          _ => null,
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      preview != null && enabled
                          ? context.alertsText.settings.preview(
                              label: widget.wallet.label,
                              usd: formatUsd(preview),
                            )
                          : context.alertsText.settings.previewEmpty,
                      style: textTheme.bodyMedium?.copyWith(
                        color: enabled
                            ? colors.textSecondary
                            : colors.textDisabled,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.alertsText.settings.scopeNote,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed: state.status == FormStatus.saving
                            ? null
                            : save,
                        child: Text(context.alertsText.settings.save),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
