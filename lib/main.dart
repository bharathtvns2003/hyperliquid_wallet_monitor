import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/app/app.dart';
import 'package:wallet_monitor/app/config/app_texts.dart';
import 'package:wallet_monitor/app/session/bloc/session_bloc.dart';
import 'package:wallet_monitor/app/session/monitor_session.dart';
import 'package:wallet_monitor/core/config/wallet_config.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/core/utils/frame_stats.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FrameStats.start();
  // Real paths on web (/wallets/0x…) so direct loads and refresh work.
  usePathUrlStrategy();
  GoRouter.optionURLReflectsImperativeAPIs = true;

  // Independent: on web the text configs are network fetches, so load them
  // alongside storage instead of one after the other.
  final (texts, storage) = await (AppTexts.load(), AppStorage.open()).wait;
  final registry = WalletRegistry.fromConfig(kConfiguredWallets);
  final connectivity = Connectivity();
  final auth = AuthBloc(storage: storage);
  final sessions = SessionBloc(
    auth: auth,
    create: (profile) => MonitorSession(
      profileId: profile.id,
      registry: registry,
      storage: storage,
      connectivity: connectivity,
    ),
  );

  runApp(
    WalletMonitorApp(
      auth: auth,
      sessions: sessions,
      registry: registry,
      storage: storage,
      texts: texts,
    ),
  );
}
