import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'bloc/auth/auth_bloc.dart';
import 'config/wallet_config.dart';
import 'config/wallets.dart';
import 'data/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Real paths on web (/wallets/0x…) so direct loads and refresh work.
  usePathUrlStrategy();
  GoRouter.optionURLReflectsImperativeAPIs = true;

  final storage = await AppStorage.open();
  final registry = WalletRegistry.fromConfig(kConfiguredWallets);
  final auth = AuthBloc(
    storage: storage,
    registry: registry,
    connectivity: Connectivity(),
  );

  runApp(WalletMonitorApp(auth: auth, registry: registry));
}
