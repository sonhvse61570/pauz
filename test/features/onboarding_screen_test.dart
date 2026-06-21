import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pauz/features/onboarding/onboarding_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/analytics.dart';
import 'package:pauz/services/onboarding_service.dart';

class RecordingAnalytics implements Analytics {
  final List<String> events = [];
  @override
  void track(String event, [Map<String, Object?> props = const {}]) =>
      events.add(event);
  @override
  void setUser(String? id) {}
  @override
  void reset() {}
}

class FakeOnboarding implements OnboardingService {
  bool done = false;
  @override
  bool isDone() => done;
  @override
  Future<void> markDone() async => done = true;
}

void main() {
  // Minimal router so the screen's `context.go('/')` resolves without
  // rendering the real home (and its provider graph).
  GoRouter router() => GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(path: '/', builder: (c, s) => const Scaffold(body: Text('home'))),
      GoRoute(
        path: '/onboarding',
        builder: (c, s) => const OnboardingScreen(),
      ),
    ],
  );

  Widget host(RecordingAnalytics analytics, FakeOnboarding onboarding) =>
      ProviderScope(
        overrides: [
          onboardingServiceProvider.overrideWithValue(onboarding),
          analyticsProvider.overrideWithValue(analytics),
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router(),
        ),
      );

  testWidgets('renders the first slide and a Skip affordance', (tester) async {
    await tester.pumpWidget(host(RecordingAnalytics(), FakeOnboarding()));
    await tester.pump();
    expect(find.byKey(const Key('onb_next')), findsOneWidget);
    expect(find.byKey(const Key('onb_skip')), findsOneWidget);
  });

  testWidgets('completing via Skip emits onboarding_completed + marks done', (
    tester,
  ) async {
    final analytics = RecordingAnalytics();
    final onboarding = FakeOnboarding();
    await tester.pumpWidget(host(analytics, onboarding));
    await tester.pump();

    await tester.tap(find.byKey(const Key('onb_skip')));
    await tester.pump();

    expect(analytics.events, contains(AnalyticsEvent.onboardingCompleted));
    expect(onboarding.done, isTrue);
  });
}
