import 'package:flutter_test/flutter_test.dart';
import 'package:librairie_scanner/main.dart';

void main() {
  testWidgets('Scanner screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const LibrairieScannerApp());
    expect(find.text('Scanner Librairie'), findsOneWidget);
  });
}