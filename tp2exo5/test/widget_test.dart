import 'package:flutter_test/flutter_test.dart';

import 'package:tp2exo5/main.dart';

void main() {
  testWidgets('registers attendee information', (WidgetTester tester) async {
    await tester.pumpWidget(const RegistrationApp());

    expect(find.text('Flutter Day'), findsOneWidget);
    expect(find.text('Amine'), findsOneWidget);
    expect(find.text('amine@mail.com'), findsOneWidget);
    expect(find.text('Places:'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase places'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    expect(find.text('Registration'), findsOneWidget);
    expect(find.text('Places: 2'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Register'), findsOneWidget);
  });

  testWidgets('places stay between one and five', (WidgetTester tester) async {
    await tester.pumpWidget(const RegistrationApp());

    await tester.tap(find.byTooltip('Decrease places'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    for (var index = 0; index < 6; index++) {
      await tester.tap(find.byTooltip('Increase places'));
      await tester.pump();
    }
    expect(find.text('5'), findsOneWidget);
  });
}
