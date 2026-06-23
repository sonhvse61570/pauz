import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/app/tokens.dart';
import 'package:pauz/app/text_styles.dart';

void main() {
  testWidgets('AppTokens resolves per brightness via context.tokens', (
    tester,
  ) async {
    late AppTokens darkTok;
    late AppTokens lightTok;
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Builder(
          builder: (c) {
            lightTok = c.tokens;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: Builder(
          builder: (c) {
            darkTok = c.tokens;
            return const SizedBox();
          },
        ),
      ),
    );
    // AnimatedTheme inside MaterialApp requires settling to reach the target theme.
    await tester.pumpAndSettle();
    expect(darkTok.nextAccent, const Color(0xFF7B73D6));
    expect(lightTok.nextAccent, AppColors.primary);
    expect(darkTok.secondaryText, AppColors.textSecondary);
    expect(darkTok.ctaShadow, isNotEmpty);
  });

  test('AppText exposes the mockup type scale', () {
    expect(AppText.statValue.fontSize, 25);
    expect(AppText.statValue.fontWeight, FontWeight.w700);
    expect(AppText.taskHero.fontSize, 28);
    expect(AppText.sectionLabel.fontWeight, FontWeight.w600);
  });
}
