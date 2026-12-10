import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/app/session/bloc/session_bloc.dart';
import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';
import 'package:wallet_monitor/core/network/api_client.dart';
import 'package:wallet_monitor/features/alerts/data/repositories/alerts_repository.dart';
import 'package:wallet_monitor/features/alerts/presentation/bloc/alerts/alerts_bloc.dart';
import 'package:wallet_monitor/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:wallet_monitor/features/trades/data/repositories/trade_filters_repository.dart';
import 'package:wallet_monitor/features/trades/presentation/providers/wallet_feeds.dart';

// Hands the current session's blocs and repositories to a page. Keyed by
// session, so a profile switch rebuilds everything below.
// Empty scaffold while signed out, for the frame before the router leaves.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final session = context.select((SessionBloc b) => b.state.session);
    if (session == null || session.isClosed) return const Scaffold();
    return MultiRepositoryProvider(
      key: ObjectKey(session),
      providers: [
        RepositoryProvider<ApiClient>.value(value: session.apiClient),
        RepositoryProvider<RateLimiter>.value(value: session.rateLimiter),
        RepositoryProvider<AlertsRepository>.value(
          value: session.alertsRepository,
        ),
        RepositoryProvider<WalletFeeds>.value(value: session.walletFeeds),
        RepositoryProvider<TradeFiltersRepository>.value(
          value: session.tradeFilters,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AlertsBloc>.value(value: session.alerts),
          BlocProvider<ConnectionBloc>.value(value: session.connection),
        ],
        child: child,
      ),
    );
  }
}
