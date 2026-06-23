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

  testWidgets('SectionHeader action-link color adapts to theme', (
    tester,
  ) async {
    // Dark theme: nextAccent = #7B73D6
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: const Scaffold(
          body: SectionHeader(label: 'Recent', actionLabel: 'See all'),
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('See all')).style?.color,
      const Color(0xFF7B73D6),
    );

    // Light theme: nextAccent = AppColors.primary = #534AB7
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: const Scaffold(
          body: SectionHeader(label: 'Recent', actionLabel: 'See all'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('See all')).style?.color,
      AppColors.primary,
    );
  });
}
