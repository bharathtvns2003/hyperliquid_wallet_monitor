import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/app/config/models/app_text_config.dart';
import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/models/core_text_config.dart';
import 'package:wallet_monitor/features/alerts/data/models/alerts_text_config.dart';
import 'package:wallet_monitor/features/auth/data/models/auth_text_config.dart';
import 'package:wallet_monitor/features/connection/data/models/connection_text_config.dart';
import 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text_config.dart';
import 'package:wallet_monitor/features/trades/data/models/trades_text_config.dart';
import 'package:wallet_monitor/features/watchlist/data/models/watchlist_text_config.dart';

// Every text config, parsed once at startup and provided above the router.
class AppTexts {
  const AppTexts({
    required this.core,
    required this.app,
    required this.auth,
    required this.alerts,
    required this.trades,
    required this.connection,
    required this.watchlist,
    required this.diagnostics,
  });

  final CoreTextConfig core;
  final AppTextConfig app;
  final AuthTextConfig auth;
  final AlertsTextConfig alerts;
  final TradesTextConfig trades;
  final ConnectionTextConfig connection;
  final WatchlistTextConfig watchlist;
  final DiagnosticsTextConfig diagnostics;

  static Future<AppTexts> load({AssetBundle? bundle}) async {
    Future<T> read<T>(String asset, T Function(Json) fromJson) =>
        loadJsonConfig(asset, fromJson, bundle: bundle);

    final (
      core,
      app,
      auth,
      alerts,
      trades,
      connection,
      watchlist,
      diagnostics,
    ) = await (
      read(CoreTextConfig.asset, CoreTextConfig.fromJson),
      read(AppTextConfig.asset, AppTextConfig.fromJson),
      read(AuthTextConfig.asset, AuthTextConfig.fromJson),
      read(AlertsTextConfig.asset, AlertsTextConfig.fromJson),
      read(TradesTextConfig.asset, TradesTextConfig.fromJson),
      read(ConnectionTextConfig.asset, ConnectionTextConfig.fromJson),
      read(WatchlistTextConfig.asset, WatchlistTextConfig.fromJson),
      read(DiagnosticsTextConfig.asset, DiagnosticsTextConfig.fromJson),
    ).wait;
    return AppTexts(
      core: core,
      app: app,
      auth: auth,
      alerts: alerts,
      trades: trades,
      connection: connection,
      watchlist: watchlist,
      diagnostics: diagnostics,
    );
  }

  Widget provide({required Widget child}) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider.value(value: core),
      RepositoryProvider.value(value: app),
      RepositoryProvider.value(value: auth),
      RepositoryProvider.value(value: alerts),
      RepositoryProvider.value(value: trades),
      RepositoryProvider.value(value: connection),
      RepositoryProvider.value(value: watchlist),
      RepositoryProvider.value(value: diagnostics),
    ],
    child: child,
  );
}
