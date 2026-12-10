import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/trade_feed/trade_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/models/side_filter.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';

// Symbol search and the all / buy / sell toggle.
class TradeFilterBar extends StatefulWidget {
  const TradeFilterBar({super.key});

  @override
  State<TradeFilterBar> createState() => _TradeFilterBarState();
}

class _TradeFilterBarState extends State<TradeFilterBar> {
  late final _symbolCtl = TextEditingController(
    text: context.read<TradeFeedBloc>().state.symbol,
  );

  TradeFeedBloc get _bloc => context.read<TradeFeedBloc>();

  @override
  void dispose() {
    _symbolCtl.dispose();
    super.dispose();
  }

  void _clear() {
    _symbolCtl.clear();
    setState(() {});
    _bloc.add(const TradeFeedSymbolChanged(''));
  }

  @override
  Widget build(BuildContext context) {
    final text = context.tradesText.filters;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _symbolCtl,
                  onChanged: (v) {
                    setState(() {});
                    _bloc.add(TradeFeedSymbolChanged(v));
                  },
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                    LengthLimitingTextInputFormatter(20),
                  ],
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: text.symbol,
                    hintText: text.symbolHint,
                    border: const OutlineInputBorder(),
                    suffixIcon: _symbolCtl.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: text.clear,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _clear,
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BlocSelector<TradeFeedBloc, TradeFeedState, FillSide?>(
                selector: (s) => s.side,
                builder: (context, side) => SegmentedButton<SideFilter>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: SideFilter.all,
                      label: Text(text.all),
                    ),
                    ButtonSegment(
                      value: SideFilter.buy,
                      label: Text(text.buy),
                    ),
                    ButtonSegment(
                      value: SideFilter.sell,
                      label: Text(text.sell),
                    ),
                  ],
                  selected: {SideFilter.of(side)},
                  onSelectionChanged: (s) =>
                      _bloc.add(TradeFeedSideChanged(s.first.side)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
