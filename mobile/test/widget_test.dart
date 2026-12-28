import 'package:flutter_test/flutter_test.dart';
import 'package:fahmtools/main.dart';

void main() {
  testWidgets('fahmtools renders home screen, flips hero card, and navigates to JSON Formatter', (tester) async {
    await tester.pumpWidget(const FahmToolsApp());
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('fahmtools'), findsWidgets);
    expect(find.text('GREATEST HITS'), findsOneWidget);
    expect(find.text('JSON Formatter'), findsWidgets);

    // Verify 3D hero flip card responds to tap
    await tester.tap(find.text('A collection of small, low-stakes tools.'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('108 LIVE · 0 UPCOMING · 100% OFFLINE'), findsOneWidget);

    await tester.ensureVisible(find.text('JSON Formatter').first);
    await tester.tap(find.text('JSON Formatter').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('SOURCE JSON'), findsOneWidget);
    expect(find.text('VALID'), findsOneWidget);
  });
}
