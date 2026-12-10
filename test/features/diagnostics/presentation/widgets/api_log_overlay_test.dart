import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/features/diagnostics/presentation/widgets/api_log_overlay.dart';

import '../../../../widget_helpers.dart';

void main() {
  Future<void> openPanel(WidgetTester tester) async {
    await tester.pumpWidget(
      withTexts(const ApiLogOverlay(child: SizedBox.expand())),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
  }

  final title = find.text(testTexts.diagnostics.apiLog.title);

  testWidgets('swiping left closes the panel', (tester) async {
    await openPanel(tester);
    expect(title, findsOneWidget);

    await tester.fling(title, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(title, findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
  });

  testWidgets('swiping right keeps the panel open', (tester) async {
    await openPanel(tester);

    await tester.fling(title, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
  });
}
