import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tp2exo4/main.dart';

void main() {
  testWidgets('marks tasks complete and counts completed tasks', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TaskApp());

    expect(find.text('Done: 1 / 3'), findsOneWidget);
    expect(find.text('Read course'), findsOneWidget);

    await tester.tap(find.text('Build app'));
    await tester.pump();

    expect(find.text('Done: 2 / 3'), findsOneWidget);
  });

  testWidgets('adds a new task from the add task form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TaskApp());

    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('New task'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Review navigation');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Review navigation'), findsOneWidget);
    expect(find.text('Done: 1 / 4'), findsOneWidget);
  });
}
