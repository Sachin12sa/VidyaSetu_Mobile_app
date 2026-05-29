import 'package:flutter_test/flutter_test.dart';
import 'package:shikshara_app/main.dart';

void main() {
  testWidgets('App smoke test — launches without throwing', (WidgetTester tester) async {
    await tester.pumpWidget(const ShiksharaApp());
    expect(find.byType(ShiksharaApp), findsOneWidget);
  });
}
