import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_pro/main.dart';

void main() {
  testWidgets('InventoryPro dapat diinisialisasi', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(MyApp), findsOneWidget);
  });
}