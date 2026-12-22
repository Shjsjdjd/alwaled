import 'package:flutter_test/flutter_test.dart';
import 'package:smart_tourism_app/main.dart';

void main() {
  testWidgets('Kazdura app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const KazduraApp());

    expect(find.text('KAZDURA'), findsOneWidget);
  });
}