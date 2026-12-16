import 'package:flutter_test/flutter_test.dart';

import 'package:appambit_sdk_push_notifications_example/main.dart';

void main() {
  testWidgets('Shows the example screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.text('AppAmbit push example'), findsOneWidget);
  });
}
