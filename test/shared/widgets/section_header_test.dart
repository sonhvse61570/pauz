// test/shared/widgets/section_header_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/shared/widgets/section_header.dart';

void main() {
  testWidgets('SectionHeader uppercases label and fires action', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: SectionHeader(
            label: 'Recent',
            actionLabel: 'See all',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('RECENT'), findsOneWidget);
    await tester.tap(find.text('See all'));
    expect(tapped, isTrue);
  });
}
