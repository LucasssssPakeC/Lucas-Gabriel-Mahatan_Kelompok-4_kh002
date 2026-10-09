import 'package:flutter_test/flutter_test.dart';

import 'package:test_week4/main.dart';

void main() {
  testWidgets('app shows design demo content', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Design System Demo'), findsOneWidget);
    expect(find.text('Universitas Esa Unggul'), findsOneWidget);
    expect(find.text('Pergi ke GMAPS'), findsOneWidget);
    expect(find.text('button ke 2'), findsOneWidget);
  });
}
