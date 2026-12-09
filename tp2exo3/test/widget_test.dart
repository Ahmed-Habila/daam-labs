import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tp2exo3/main.dart';

void main() {
  testWidgets('edits and saves profile information', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProfileApp());

    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Sara'), findsOneWidget);
    expect(find.text('sara@mail.com'), findsOneWidget);
    expect(find.text('Constantine'), findsOneWidget);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));

    await tester.enterText(find.byType(TextField).at(0), 'Nadia');
    await tester.enterText(find.byType(TextField).at(1), 'nadia@mail.com');
    await tester.enterText(find.byType(TextField).at(2), 'Algiers');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Nadia'), findsOneWidget);
    expect(find.text('nadia@mail.com'), findsOneWidget);
    expect(find.text('Algiers'), findsOneWidget);
    expect(find.text('Sara'), findsNothing);
  });
}
