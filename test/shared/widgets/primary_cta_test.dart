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

  testWidgets('PrimaryCta no-icon path renders label with no Icon widget', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: PrimaryCta(label: 'Save', onPressed: () {}),
        ),
      ),
    );
    expect(find.text('Save'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('PrimaryCta disabled path has null onPressed', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: const Scaffold(body: PrimaryCta(label: 'Save', onPressed: null)),
      ),
    );
    final btn = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(btn.onPressed, isNull);
  });
}
