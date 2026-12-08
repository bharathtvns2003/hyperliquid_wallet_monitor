import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/trade_feed/trade_feed_bloc.dart';
import '../bloc/wallet_feed/wallet_feed_bloc.dart';
import '../config/wallets.dart';
import '../core/address.dart';
import '../core/format.dart';
import '../core/perf.dart';
import '../data/fill.dart';
import 'message_screen.dart';
import 'session_gate.dart';
import 'widgets.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key, required this.rawAddress});

  /// Untrusted path parameter.
  final String rawAddress;

  @override
  Widget build(BuildContext context) {
    if (normalizeAddress(rawAddress) == null) {
      return const MessageScreen(
        title: 'Invalid wallet',
        message: 'The link does not contain a valid wallet address.',
      );
    }
    final wallet = context.read<WalletRegistry>().byAddress(rawAddress);
    if (wallet == null) {
      return MessageScreen(
        title: 'Unknown wallet',
        message:
            '${shortenAddress(rawAddress.toLowerCase())} is not one of '
            'the configured wallets.',
      );
    }
    return SessionGate(
      builder: (context, session) {
        final feed = session.feedFor(wallet.address);
        if (feed == null) return const Scaffold();
        return BlocProvider.value(
          key: ObjectKey(session),
          value: feed,
          child: BlocProvider(
            // Attaches on create, detaches on close (screen popped / sign-out).
            create: (_) => TradeFeedBloc(feed),
            child: _WalletFeedView(wallet: wallet),
          ),
        );
      },
    );
  }
}

class _WalletFeedView extends StatefulWidget {
  const _WalletFeedView({required this.wallet});
  final WalletInfo wallet;

  @override
  State<_WalletFeedView> createState() => _WalletFeedViewState();
}

class _WalletFeedViewState extends State<_WalletFeedView> {
  final _scroll = ScrollController();
  final _symbolCtl = TextEditingController();

  final _openWatch = Stopwatch()..start();
  late final int _openedAtMs = DateTime.now().millisecondsSinceEpoch;
  bool _firstRowLogged = false;
  bool _historyRowsLogged = false;

  TradeFeedBloc get _bloc => context.read<TradeFeedBloc>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients) _bloc.add(TradeFeedScrolled(_scroll.offset));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _symbolCtl.dispose();
    super.dispose();
  }

  void _jumpToTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Records time-to-first-row, separating API wait from render time.
  void _measure(TradeFeedState s) {
    if (s.visibleCount == 0) return;
    final feed = _bloc.feed;
    if (!_firstRowLogged) {
      _firstRowLogged = true;
      final dataReadyAt = feed.historyAppliedAtMs;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final total = _openWatch.elapsedMilliseconds;
        final fromCache = dataReadyAt == null || dataReadyAt < _openedAtMs;
        PerfLog.record(
          'first-row ${widget.wallet.label}',
          fromCache
              ? '${total}ms after open (rows already in memory from the live '
                    'snapshot; no API wait)'
              : '${total}ms after open (API ${feed.lastHistoryNetworkMs}ms + '
                    'parse ${feed.lastHistoryParseMs}ms, render '
                    '${DateTime.now().millisecondsSinceEpoch - dataReadyAt}ms)',
        );
      });
    }
    final applied = feed.historyAppliedAtMs;
    if (!_historyRowsLogged && applied != null && applied >= _openedAtMs) {
      _historyRowsLogged = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        PerfLog.record(
          'history-rows ${widget.wallet.label}',
          '${_openWatch.elapsedMilliseconds}ms after open: API wait '
              '${feed.lastHistoryNetworkMs}ms, parse '
              '${feed.lastHistoryParseMs}ms, render '
              '${DateTime.now().millisecondsSinceEpoch - applied}ms, '
              '${s.feed.fills.length} fills',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return BlocListener<TradeFeedBloc, TradeFeedState>(
      listenWhen: (a, b) => a.filterSeq != b.filterSeq,
      listener: (_, _) => _jumpToTop(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.wallet.label),
          actions: [
            IconButton(
              tooltip: 'Alert settings',
              icon: const Icon(Icons.add_alert_outlined),
              onPressed: () =>
                  context.push('/wallets/${widget.wallet.address}/alert'),
            ),
            const InboxButton(),
            const SessionMenu(),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      widget.wallet.address,
                      style: theme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const ConnectionBadge(),
                        const Spacer(),
                        BlocSelector<WalletFeedBloc, WalletFeedState, int?>(
                          selector: (s) => s.latest?.time,
                          builder: (context, t) => t == null
                              ? const SizedBox.shrink()
                              : RelativeTime(
                                  t,
                                  prefix: 'Last trade ',
                                  style: theme.bodySmall,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SocketBanner(),
              const _StatusBanners(),
              _filterBar(),
              const Divider(height: 1),
              Expanded(
                child: BlocBuilder<TradeFeedBloc, TradeFeedState>(
                  builder: (context, s) {
                    _measure(s);
                    return _list(context, s);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _symbolCtl,
              onChanged: (v) => _bloc.add(TradeFeedSymbolChanged(v)),
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.search,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                LengthLimitingTextInputFormatter(20),
              ],
              decoration: InputDecoration(
                isDense: true,
                labelText: 'Symbol',
                hintText: 'e.g. BTC',
                border: const OutlineInputBorder(),
                suffixIcon: ValueListenableBuilder(
                  valueListenable: _symbolCtl,
                  builder: (context, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _symbolCtl.clear();
                            _bloc.add(const TradeFeedSymbolChanged(''));
                          },
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          BlocSelector<TradeFeedBloc, TradeFeedState, FillSide?>(
            selector: (s) => s.side,
            builder: (context, side) => SegmentedButton<_SideFilter>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _SideFilter.all, label: Text('All')),
                ButtonSegment(value: _SideFilter.buy, label: Text('Buy')),
                ButtonSegment(value: _SideFilter.sell, label: Text('Sell')),
              ],
              selected: {
                switch (side) {
                  null => _SideFilter.all,
                  FillSide.buy => _SideFilter.buy,
                  FillSide.sell => _SideFilter.sell,
                },
              },
              onSelectionChanged: (s) => _bloc.add(
                TradeFeedSideChanged(switch (s.first) {
                  _SideFilter.all => null,
                  _SideFilter.buy => FillSide.buy,
                  _SideFilter.sell => FillSide.sell,
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, TradeFeedState s) {
    final feed = s.feed;
    if (s.filtered.isEmpty) {
      if (feed.fills.isEmpty &&
          (feed.historyStatus == HistoryStatus.loading ||
              !feed.hasLoadedSomething)) {
        return const Center(child: CircularProgressIndicator());
      }
      final msg = feed.fills.isNotEmpty
          ? 'No loaded fills match the filters.'
          : 'Hyperliquid returned no perpetual fills for this wallet.';
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(msg, textAlign: TextAlign.center),
          ),
          _Footer(feed: feed),
        ],
      );
    }

    final visible = s.visibleCount;
    return Stack(
      children: [
        Scrollbar(
          controller: _scroll,
          child: ListView.builder(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 8,
            ),
            itemExtent: kFillRowExtent,
            itemCount: visible + 1,
            itemBuilder: (context, i) {
              if (i == visible) return _Footer(feed: feed);
              final fill = s.visibleAt(i);
              return FillRow(fill, key: ValueKey(fill.key));
            },
          ),
        ),
        if (s.pending > 0)
          Positioned(
            top: 8,
            left: 0,
            right: 0,
            child: Center(
              child: FilledButton.icon(
                onPressed: () {
                  _bloc.add(const TradeFeedLatestShown());
                  _jumpToTop();
                },
                icon: const Icon(Icons.arrow_upward, size: 16),
                label: Text(
                  s.pending == 1 ? '1 new trade' : '${s.pending} new trades',
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusBanners extends StatelessWidget {
  const _StatusBanners();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletFeedBloc, WalletFeedState>(
      buildWhen: (a, b) =>
          a.historyStatus != b.historyStatus ||
          a.historyError != b.historyError ||
          a.gaps != b.gaps ||
          a.syncStatus != b.syncStatus ||
          a.malformedCount != b.malformedCount,
      builder: (context, feed) {
        final bloc = context.read<WalletFeedBloc>();
        final children = <Widget>[];
        switch (feed.historyStatus) {
          case HistoryStatus.loading:
            children.add(const LinearProgressIndicator(minHeight: 2));
          case HistoryStatus.error:
            children.add(
              InfoBanner(
                text:
                    'Recent history failed to load: ${feed.historyError}. '
                    'Showing live fills only.',
                icon: Icons.error_outline,
                color: Colors.red,
                actionLabel: 'Retry',
                onAction: () => bloc.add(const WalletFeedHistoryRequested()),
              ),
            );
          case HistoryStatus.notLoaded:
          case HistoryStatus.loaded:
            break;
        }
        final recovering = feed.syncStatus == SyncStatus.recovering;
        for (final g in feed.gaps) {
          children.add(
            InfoBanner(
              text:
                  'Fills between ${formatFillTime(g.from)} and '
                  '${formatFillTime(g.to)} may be missing. ${g.reason}',
              icon: Icons.warning_amber,
              actionLabel: recovering ? null : 'Retry',
              onAction: recovering
                  ? null
                  : () => bloc.add(const WalletFeedGapRetryRequested()),
            ),
          );
        }
        if (feed.malformedCount > 0) {
          children.add(
            InfoBanner(
              text:
                  '${feed.malformedCount} malformed records from the API '
                  'were skipped.',
            ),
          );
        }
        return Column(mainAxisSize: MainAxisSize.min, children: children);
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.feed});
  final WalletFeedState feed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme.bodySmall;
    final bloc = context.read<WalletFeedBloc>();
    if (feed.historyStatus != HistoryStatus.loaded) {
      return const SizedBox(height: kFillRowExtent);
    }
    if (feed.loadingOlder) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (feed.reachedStart) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Start of available history (${feed.fills.length} fills loaded; '
            'the API exposes at most the 10,000 most recent fills).',
            style: theme,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (feed.olderError != null)
            Flexible(
              child: Text(
                feed.olderError!,
                style: theme?.copyWith(color: Colors.red),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          TextButton(
            onPressed: () => bloc.add(const WalletFeedOlderRequested()),
            child: Text(feed.olderError != null ? 'Retry' : 'Load older fills'),
          ),
        ],
      ),
    );
  }
}

enum _SideFilter { all, buy, sell }
