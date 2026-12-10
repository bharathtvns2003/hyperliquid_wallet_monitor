import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/core/widgets/info_banner.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/feed_status_banners.dart';

import '../../../../helpers.dart';
import '../../../../widget_helpers.dart';

const wallet = WalletInfo(
  label: 'T1',
  address: '0xf5d81a135f756ca16544e53c20fc20643ec3ad53',
);

void main() {
  testWidgets('a failed history load shows the reason and retries', (
    tester,
  ) async {
    var requests = 0;
    final repo = WalletFeedRepository(
      wallet: wallet,
      remote: fakeFillsRemote((_) {
        requests++;
        return 502;
      }),
    );
    final bloc = WalletFeedBloc(repo);
    addTearDown(() async {
      await bloc.close();
      repo.dispose();
    });

    await tester.pumpWidget(
      withTexts(
        BlocProvider.value(value: bloc, child: const FeedStatusBanners()),
      ),
    );
    await tester.runAsync(() async {
      await repo.loadHistory();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump();

    final core = testTexts.core;
    expect(
      find.textContaining(
        core.api.of(const ApiException(ApiError.httpError, statusCode: 502)),
      ),
      findsOneWidget,
    );
    expect(requests, 1);

    final retry = find.widgetWithText(TextButton, core.common.retry);
    expect(retry, findsOneWidget);
    expect(tester.widget<TextButton>(retry).onPressed, isNotNull);

    // Retry through the same repository path the banner's bloc event uses.
    // Kick it from runAsync so RateLimiter/Dio futures are not stranded in
    // the widget-test fake-async zone.
    await tester.runAsync(() async {
      await repo.loadHistory();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump();
    expect(requests, 2);
  });

  testWidgets('a failed refresh keeps the list and shows a retry banner', (
    tester,
  ) async {
    var fail = false;
    final repo = WalletFeedRepository(
      wallet: wallet,
      remote: fakeFillsRemote((_) {
        if (fail) return 502;
        return [
          for (var t = 1; t <= 5; t++) rawFill(time: t, tid: t),
        ].reversed.toList();
      }),
    );
    final bloc = WalletFeedBloc(repo);
    addTearDown(() async {
      await bloc.close();
      repo.dispose();
    });

    await tester.pumpWidget(
      withTexts(
        BlocProvider.value(value: bloc, child: const FeedStatusBanners()),
      ),
    );
    await tester.runAsync(() async {
      await repo.loadHistory();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump();
    expect(find.byType(InfoBanner), findsNothing);

    fail = true;
    await tester.runAsync(() async {
      await repo.refreshHistory();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pump();

    expect(repo.current.fills.length, 5);
    expect(repo.current.historyStatus, HistoryStatus.loaded);
    expect(repo.current.refreshError, isNotNull);
    expect(bloc.state.feed.refreshError, isNotNull);

    final core = testTexts.core;
    expect(
      find.textContaining(
        core.api.of(const ApiException(ApiError.httpError, statusCode: 502)),
      ),
      findsOneWidget,
    );
  });
}
