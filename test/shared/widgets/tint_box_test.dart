// test/shared/widgets/tint_box_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/tint_box.dart';

void main() {
  testWidgets('TintBox renders its child', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: const Scaffold(
          body: TintBox(variant: TintVariant.success, child: Text('hi')),
        ),
      ),
    );
    expect(find.text('hi'), findsOneWidget);
    expect(find.byType(TintBox), findsOneWidget);
  });
}
