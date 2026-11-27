import 'package:champapp/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('ChampionshipApp builds Clubs screen and opens Add Club dialog',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ChampionshipApp());
    await tester.pump();

    expect(find.text('Clubs'), findsWidgets);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Add Club'), findsOneWidget);
  });
}