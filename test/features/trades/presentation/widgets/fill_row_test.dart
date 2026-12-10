import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/hyperliquid/models/fill_model.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/fill_row.dart';

import '../../../../helpers.dart';
import '../../../../widget_helpers.dart';

void main() {
  final fill = FillModel.fromJson(
    rawFill(
      time: 1796900000000,
      tid: 1,
      coin: 'USELESS',
      px: '0.023958',
      sz: '539000.0',
    ),
  )!;

  // The default test font is far wider than a phone's, so load Roboto from
  // the Flutter SDK to measure realistic widths.
  setUpAll(() async {
    final bytes = File(
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    ).readAsBytesSync();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('shows the whole time and size on a phone at ${scale}x text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        withTexts(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: ListView(children: [FillRow(fill)]),
          ),
        ),
      );

      expect(tester.takeException(), isNull, reason: 'no overflow');
      for (final text in [
        formatFillTime(fill.time),
        testTexts.trades.list.fillSize(sz: fill.sz, px: fill.px),
      ]) {
        final line = tester.renderObject<RenderParagraph>(find.text(text));
        expect(line.didExceedMaxLines, isFalse, reason: text);
      }
    });
  }

  testWidgets('shows the API direction next to the symbol', (tester) async {
    await tester.pumpWidget(withTexts(ListView(children: [FillRow(fill)])));
    expect(
      find.textContaining('Open Long', findRichText: true),
      findsOneWidget,
    );
  });
}
