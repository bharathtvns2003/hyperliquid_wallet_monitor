import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/app/routing/destinations.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/models/side_filter.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/fill_row.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/wallet_feed_view.dart';

import 'support.dart';

// flutter test integration_test/app_flow_test.dart -d <device>
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('link, sign-in, background and resume, bad links, sign-out', (
    tester,
  ) async {
    final texts = await launchClean();
    final signIn = texts.auth.signIn;
    await pumpUntil(tester, find.text(signIn.continueAs(name: 'Alice')));

    // A wallet link while signed out waits for sign-in instead of opening.
    openAppLink(Uri.parse('walletdemo://wallets/$trader1'), signedIn: false);
    await pumpUntil(tester, find.text(signIn.continueToLink));

    await tester.tap(find.text(signIn.continueAs(name: 'Alice')));
    await pumpUntil(tester, find.byType(WalletFeedView));
    expect(Navigation.currentPath, AppRoutes.wallet(trader1));

    // Real fills from Hyperliquid.
    await pumpUntil(tester, find.byType(FillRow));

    // Filter to sells, then background and resume the app.
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<SideFilter>),
        matching: find.text(texts.trades.filters.sell),
      ),
    );
    await pumpFor(tester, const Duration(milliseconds: 500));

    ConnectionBloc connection() =>
        tester.element(find.byType(WalletFeedView)).read<ConnectionBloc>();

    final bloc = connection();
    await background(tester);
    expect(bloc.state.socket.status, SocketStatus.paused);

    await foreground(tester);
    await pumpUntil(
      tester,
      find.byWidgetPredicate(
        (_) => connection().state.socket.status == SocketStatus.open,
      ),
    );
    // Same screen, same filter, rows back on screen.
    expect(Navigation.currentPath, AppRoutes.wallet(trader1));
    final side = tester.widget<SegmentedButton<SideFilter>>(
      find.byType(SegmentedButton<SideFilter>),
    );
    expect(side.selected, {SideFilter.sell});
    await pumpUntil(tester, find.byType(FillRow));

    // A wallet that is not configured: clear error and a way back.
    openAppLink(
      Uri.parse(
        'walletdemo://wallets/0x0000000000000000000000000000000000000001',
      ),
      signedIn: true,
    );
    await pumpUntil(tester, find.text(texts.core.common.unknownWallet));
    await tester.tap(find.text(texts.core.common.backToWatchlist));
    await pumpUntil(tester, find.text(texts.watchlist.title));

    // A malformed link.
    openAppLink(Uri.parse('walletdemo://nope'), signedIn: true);
    await pumpUntil(
      tester,
      find.text(texts.app.errors.linkNotRecognised.title),
    );
    await tester.tap(find.text(texts.core.common.backToWatchlist));
    await pumpUntil(tester, find.text(texts.watchlist.title));

    // Sign out from the menu: back to sign-in, nothing of Alice's on screen.
    // Let the page transition finish, then use the menu on screen.
    await pumpFor(tester, const Duration(seconds: 1));
    await tester.tap(find.byTooltip(texts.auth.menu.tooltip).hitTestable());
    await pumpFor(tester, const Duration(milliseconds: 500));
    await tester.tap(find.text(texts.auth.menu.switchProfile));
    await pumpUntil(tester, find.text(signIn.continueAs(name: 'Alice')));
    expect(find.text(texts.watchlist.title), findsNothing);
  });
}
