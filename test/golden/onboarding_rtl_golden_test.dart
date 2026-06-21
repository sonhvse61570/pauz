import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/onboarding/onboarding_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';

/// RTL layout regression guard: renders the onboarding screen under Hebrew
/// (`he`). The Skip affordance uses AlignmentDirectional, so it mirrors to the
/// leading (left) edge under RTL — a regression to a hardcoded `left/right`
/// would shift the golden.
void main() {
  testWidgets('onboarding renders mirrored under he (RTL)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('he'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          debugShowCheckedModeBanner: false,
          home: OnboardingScreen(),
        ),
      ),
    );
    await tester.pump();

    // Sanity: directionality resolved to RTL for he.
    expect(
      Directionality.of(tester.element(find.byType(OnboardingScreen))),
      TextDirection.rtl,
    );

    await expectLater(
      find.byType(OnboardingScreen),
      matchesGoldenFile('goldens/onboarding_he.png'),
    );
  });
}
