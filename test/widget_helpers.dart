import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/app/config/app_texts.dart';
import 'package:wallet_monitor/app/config/models/app_text_config.dart';
import 'package:wallet_monitor/app/theme/app_theme.dart';
import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/models/core_text_config.dart';
import 'package:wallet_monitor/features/alerts/data/models/alerts_text_config.dart';
import 'package:wallet_monitor/features/auth/data/models/auth_text_config.dart';
import 'package:wallet_monitor/features/connection/data/models/connection_text_config.dart';
import 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text_config.dart';
import 'package:wallet_monitor/features/trades/data/models/trades_text_config.dart';
import 'package:wallet_monitor/features/watchlist/data/models/watchlist_text_config.dart';

T _parse<T>(String asset, T Function(Json) fromJson) =>
    fromJson(jsonDecode(File(asset).readAsStringSync()) as Json);

// The real JSON configs, read from disk so tests don't need the asset bundle.
final AppTexts testTexts = AppTexts(
  core: _parse(CoreTextConfig.asset, CoreTextConfig.fromJson),
  app: _parse(AppTextConfig.asset, AppTextConfig.fromJson),
  auth: _parse(AuthTextConfig.asset, AuthTextConfig.fromJson),
  alerts: _parse(AlertsTextConfig.asset, AlertsTextConfig.fromJson),
  trades: _parse(TradesTextConfig.asset, TradesTextConfig.fromJson),
  connection: _parse(ConnectionTextConfig.asset, ConnectionTextConfig.fromJson),
  watchlist: _parse(WatchlistTextConfig.asset, WatchlistTextConfig.fromJson),
  diagnostics: _parse(
    DiagnosticsTextConfig.asset,
    DiagnosticsTextConfig.fromJson,
  ),
);

Widget withTexts(Widget child) => testTexts.provide(
  child: MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: child),
  ),
);
