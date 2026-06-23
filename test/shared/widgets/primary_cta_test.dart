// test/shared/widgets/primary_cta_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/primary_cta.dart';

void main() {
  testWidgets('PrimaryCta shows label/icon and fires onPressed', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: PrimaryCta(
            label: 'Snapshot now',
            icon: Icons.pause,
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('Snapshot now'), findsOneWidget);
    expect(find.byIcon(Icons.pause), findsOneWidget);
    await tester.tap(find.byType(PrimaryCta));
    expect(tapped, isTrue);
  });
}
