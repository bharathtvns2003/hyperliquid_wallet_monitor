import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/utils/perf_log.dart';
import 'package:wallet_monitor/core/widgets/content_width.dart';
import 'package:wallet_monitor/features/alerts/presentation/widgets/inbox_button.dart';
import 'package:wallet_monitor/features/auth/presentation/widgets/session_menu.dart';
import 'package:wallet_monitor/features/connection/presentation/widgets/socket_banner.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/trade_feed/trade_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/feed_status_banners.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/trade_filter_bar.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/trade_list.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/wallet_header.dart';

class WalletFeedView extends StatefulWidget {
  const WalletFeedView({super.key, required this.wallet});
  final WalletInfo wallet;

  @override
  State<WalletFeedView> createState() => _WalletFeedViewState();
}

class _WalletFeedViewState extends State<WalletFeedView> {
  final _scroll = ScrollController();
  double _scrollOffset = 0;

  final _openWatch = Stopwatch()..start();
  // Not `late`: a late initializer runs on first read (the first row), not
  // when the page opens, which skewed the API-vs-memory split.
  final int _openedAtMs = DateTime.now().millisecondsSinceEpoch;
  bool _firstRowLogged = false;
  bool _historyRowsLogged = false;

  TradeFeedBloc get _bloc => context.read<TradeFeedBloc>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  // Only the crossings that arm or release the anchor. A fling in between
  // does not enqueue a bloc event.
  void _onScroll() {
    if (!_scroll.hasClients) return;
    final offset = _scroll.offset;
    final previous = _scrollOffset;
    _scrollOffset = offset;
    final arm =
        previous <= kTradeFeedAnchorBelow && offset > kTradeFeedAnchorBelow;
    final release =
        previous > kTradeFeedReleaseAbove && offset <= kTradeFeedReleaseAbove;
    if (arm || release) _bloc.add(TradeFeedScrolled(offset));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _jumpToTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  // Rows, empty states, the "N new" pill, and the footer. Not gaps/sync.
  static bool _tradeListChanged(TradeFeedState a, TradeFeedState b) =>
      a.pending != b.pending ||
      a.filterSeq != b.filterSeq ||
      a.symbol != b.symbol ||
      a.side != b.side ||
      a.feed.version != b.feed.version ||
      a.feed.historyStatus != b.feed.historyStatus ||
      a.feed.loadingOlder != b.feed.loadingOlder ||
      a.feed.reachedStart != b.feed.reachedStart ||
      a.feed.atCapacity != b.feed.atCapacity ||
      a.feed.olderError != b.feed.olderError ||
      a.feed.snapshotSeen != b.feed.snapshotSeen;

  // first row: how long we waited on the API vs just painting
  void _measure(TradeFeedState s) {
    if (s.visibleCount == 0) return;
    final timings = _bloc.repository.timings;
    final text = context.tradesText.timings;
    if (!_firstRowLogged) {
      _firstRowLogged = true;
      final dataReadyAt = timings.historyAppliedAtMs;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final total = _openWatch.elapsedMilliseconds;
        final fromCache = dataReadyAt == null || dataReadyAt < _openedAtMs;
        PerfLog.record(
          text.firstRowLabel(wallet: widget.wallet.label),
          fromCache
              ? text.firstRowFromMemory(total: total)
              : text.firstRowFromApi(
                  total: total,
                  api: timings.historyNetworkMs ?? 0,
                  parse: timings.historyParseMs ?? 0,
                  render: DateTime.now().millisecondsSinceEpoch - dataReadyAt,
                ),
        );
      });
    }
    final applied = timings.historyAppliedAtMs;
    if (!_historyRowsLogged && applied != null && applied >= _openedAtMs) {
      _historyRowsLogged = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        PerfLog.record(
          text.historyRowsLabel(wallet: widget.wallet.label),
          text.historyRows(
            total: _openWatch.elapsedMilliseconds,
            api: timings.historyNetworkMs ?? 0,
            parse: timings.historyParseMs ?? 0,
            render: DateTime.now().millisecondsSinceEpoch - applied,
            fills: s.feed.fills.length,
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TradeFeedBloc, TradeFeedState>(
      listenWhen: (a, b) => a.filterSeq != b.filterSeq,
      listener: (_, _) => _jumpToTop(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.wallet.label),
          actions: [
            BlocSelector<WalletFeedBloc, WalletFeedState, bool>(
              selector: (s) =>
                  s.feed.refreshing ||
                  s.feed.historyStatus == HistoryStatus.loading,
              builder: (context, busy) {
                if (busy) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                return IconButton(
                  tooltip: context.tradesText.wallet.refresh,
                  icon: const Icon(Icons.refresh),
                  onPressed: () => context.read<WalletFeedBloc>().add(
                    const WalletFeedRefreshRequested(),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: context.tradesText.wallet.alertSettings,
              icon: const Icon(Icons.add_alert_outlined),
              onPressed: () =>
                  Navigation.push(AppRoutes.walletAlert(widget.wallet.address)),
            ),
            const InboxButton(),
            const SessionMenu(),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            maxWidth: ContentWidth.wide,
            child: Column(
              children: [
                WalletHeader(address: widget.wallet.address),
                const SocketBanner(),
                const FeedStatusBanners(),
                const TradeFilterBar(),
                const Divider(height: 1),
                Expanded(
                  child: BlocBuilder<TradeFeedBloc, TradeFeedState>(
                    // Skip sync/gap/malformed noise — banners own those.
                    buildWhen: _tradeListChanged,
                    builder: (context, s) {
                      _measure(s);
                      return TradeList(
                        state: s,
                        controller: _scroll,
                        onJumpToTop: _jumpToTop,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
