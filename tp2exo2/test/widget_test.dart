import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tp2exo2/main.dart';

void main() {
  testWidgets('changes quantity, updates total, and confirms order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProductApp());

    expect(find.text('Sneakers'), findsOneWidget);
    expect(find.text('Unit price: 40'), findsOneWidget);
    expect(find.text('Quantity:'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();

    expect(find.text('2'), findsOneWidget);
    expect(find.text('Total: 80'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Confirm'),
      500,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Order summary'), findsOneWidget);
    expect(find.text('Quantity: 2'), findsOneWidget);
    expect(find.text('Total: 80'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Sneakers'), findsOneWidget);
  });

  testWidgets('quantity stays between one and ten', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProductApp());

    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.pump();
    expect(find.text('Quantity:'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    for (var index = 0; index < 12; index++) {
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
    }
    expect(find.text('10'), findsOneWidget);
  });
}
