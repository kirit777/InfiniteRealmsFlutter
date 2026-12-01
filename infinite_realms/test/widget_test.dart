import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_realms/main.dart';

void main() {
  testWidgets('Infinite Realms main menu renders', (WidgetTester tester) async {
    await tester.pumpWidget(const InfiniteRealmsApp());

    expect(find.text('INFINITE REALMS'), findsOneWidget);
    expect(find.text('ENTER INFINITE WORLD'), findsOneWidget);
  });
}