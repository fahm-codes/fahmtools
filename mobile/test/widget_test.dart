import 'package:flutter_test/flutter_test.dart';
import 'package:fahmtools/main.dart';

void main() {
  testWidgets('fahmtools renders home screen and navigates to JSON Formatter', (tester) async {
    await tester.pumpWidget(const FahmToolsApp());
    await tester.pumpAndSettle();

    expect(find.text('fahmtools'), findsWidgets);
    expect(find.text('GREATEST HITS'), findsOneWidget);
    expect(find.text('JSON Formatter'), findsWidgets);

    await tester.ensureVisible(find.text('JSON Formatter').first);
    await tester.tap(find.text('JSON Formatter').first);
    await tester.pumpAndSettle();

    expect(find.text('SOURCE JSON'), findsOneWidget);
    expect(find.text('VALID'), findsOneWidget);
  });
}
