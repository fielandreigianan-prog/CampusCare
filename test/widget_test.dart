import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_fiel/main.dart';

void main() {
  testWidgets('CampusCare App loads dashboard smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CampusCareApp());
    expect(find.text('CampusCare CICT'), findsWidgets);
  });
}
