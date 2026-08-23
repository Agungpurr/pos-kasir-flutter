import 'package:flutter_test/flutter_test.dart';

import 'package:pos_kasir/main.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const QuickPosApp());
    expect(find.byType(QuickPosApp), findsOneWidget);
  });
}
