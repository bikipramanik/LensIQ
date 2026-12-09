import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lensiq/main.dart';

void main() {
  testWidgets('LensIQ app renders and toggles theme via AppCubit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LensIQApp());

    expect(find.text('LensIQ'), findsWidgets);
    expect(find.text('Cubit state management ready'), findsOneWidget);
    expect(find.byIcon(Icons.light_mode), findsOneWidget);

    await tester.tap(find.byIcon(Icons.light_mode));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
  });
}
