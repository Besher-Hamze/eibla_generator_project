import 'package:flutter_test/flutter_test.dart';
import 'package:ebla_projects/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const EblaApp());
    expect(find.text('جامعة إيبلا الخاصة'), findsOneWidget);
  });
}
