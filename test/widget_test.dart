import 'package:flutter_test/flutter_test.dart';
import 'package:smartwatt/main.dart';

void main() {
  testWidgets('WATTNEX app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const WattnexApp());

    // Verify that WATTNEX branding is present.
    expect(find.text('WATTNEX'), findsWidgets);
  });
}
