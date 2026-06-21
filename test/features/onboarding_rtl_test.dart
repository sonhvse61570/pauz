import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/onboarding/onboarding_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';

// RTL layout regression guard. The Skip affordance uses AlignmentDirectional,
// so it sits on the trailing (right) edge under LTR and mirrors to the leading
// (left) edge under RTL (`he`). A regression to a hardcoded left/right would
// stop it from flipping. This asserts layout positions rather than pixels, so
// it's stable across machines (unlike a golden image).
Future<double> _skipCenterX(WidgetTester tester, String locale) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        home: const OnboardingScreen(),
      ),
    ),
  );
  await tester.pump();
  return tester.getCenter(find.byKey(const Key('onb_skip'))).dx;
}

void main() {
  testWidgets('Skip affordance mirrors sides between LTR (en) and RTL (he)', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final enX = await _skipCenterX(tester, 'en');
    expect(
      Directionality.of(tester.element(find.byType(OnboardingScreen))),
      TextDirection.ltr,
    );
    expect(enX, greaterThan(195), reason: 'LTR: Skip sits on the right');

    final heX = await _skipCenterX(tester, 'he');
    expect(
      Directionality.of(tester.element(find.byType(OnboardingScreen))),
      TextDirection.rtl,
    );
    expect(heX, lessThan(195), reason: 'RTL: Skip mirrors to the left');
  });
}
