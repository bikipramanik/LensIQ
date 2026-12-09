import 'package:flutter_test/flutter_test.dart';

import 'package:lensiq/main.dart';

void main() {
  testWidgets('LensIQ UI renders core sections and switches modes via Cubit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LensIQApp());

    expect(find.text('LensIQ'), findsOneWidget);
    expect(find.text('AntiGravity AI'), findsOneWidget);
    expect(find.text('Solve & Explain'), findsWidgets);
    expect(find.text('Summarize'), findsOneWidget);
    expect(find.text('Extract Data'), findsOneWidget);
    expect(find.text('Ask Anything'), findsOneWidget);
    expect(find.text('Captured'), findsOneWidget);
    expect(find.text('✦ AI Insight'), findsOneWidget);
    expect(find.text('Snap Photo'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);

    await tester.tap(find.text('Summarize'));
    await tester.pumpAndSettle();

    expect(
      find.text('Definite Integral & Area Under a Parabolic Curve'),
      findsOneWidget,
    );
  });
}
