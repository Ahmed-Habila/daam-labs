import 'package:flutter_test/flutter_test.dart';

import 'package:tp2exo1/main.dart';

void main() {
  testWidgets('opens movie details and returns to the movie list', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MovieApp());

    expect(find.text('Movie Library'), findsOneWidget);
    expect(find.text('Inception'), findsOneWidget);

    await tester.tap(find.text('Inception'));
    await tester.pumpAndSettle();

    expect(find.text('Movie details'), findsOneWidget);
    expect(find.text('Science fiction  •  2010  •  2h 28min'), findsOneWidget);
    expect(
      find.text(
        'A skilled thief who steals secrets through dreams is '
        'offered a chance to erase his past by planting an idea in someone’s mind.',
      ),
      findsOneWidget,
    );
    expect(find.text('Back to movies'), findsOneWidget);

    await tester.tap(find.text('Back to movies'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a movie'), findsOneWidget);
    expect(find.text('Movie details'), findsNothing);
  });
}
