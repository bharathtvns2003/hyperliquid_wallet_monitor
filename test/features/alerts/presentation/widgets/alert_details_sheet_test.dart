import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_item.dart';
import 'package:wallet_monitor/features/alerts/presentation/widgets/alert_details_sheet.dart';

import '../../../../widget_helpers.dart';

void main() {
  const longLabel = 'A very long wallet label that used to be cut off';
  const address = '0x1234567890abcdef1234567890abcdef12345678';
  const item = AlertItem(
    id: 'a1',
    address: address,
    label: longLabel,
    coin: 'BTC',
    side: FillSide.buy,
    px: '97123.5',
    sz: '1.25',
    notional: 121404.38,
    threshold: 100000,
    fillTime: 1700000000000,
    createdAt: 1700000001000,
  );

  testWidgets('shows every alert field in full', (tester) async {
    await tester.pumpWidget(
      withTexts(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAlertDetails(context, item),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final text = testTexts.alerts.details;
    expect(find.text(text.title(coin: 'BTC')), findsOneWidget);
    expect(find.text(longLabel), findsOneWidget);
    expect(find.text(address), findsOneWidget);
    expect(find.text('97123.5'), findsOneWidget);
    expect(find.text('1.25'), findsOneWidget);
    expect(find.text(r'$121,404.38'), findsOneWidget);
    expect(find.text(r'$100,000.00'), findsOneWidget);
    expect(find.text(text.openWallet), findsOneWidget);
    expect(find.text(text.editRule), findsOneWidget);
  });
}
