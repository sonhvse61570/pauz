import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pauz/app/router.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Widget _host(GoRouter router) => ProviderScope(
  overrides: [
    recentSnapshotsProvider.overrideWith((ref) => Stream.value(<Snapshot>[])),
  ],
  child: MaterialApp.router(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  ),
);

void main() {
  testWidgets('redirects to /onboarding when not done', (tester) async {
    final router = buildRouter(isOnboardingDone: () => false);
    await tester.pumpWidget(_host(router));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/onboarding');
  });

  testWidgets('stays on home when onboarding is done', (tester) async {
    final router = buildRouter(isOnboardingDone: () => true);
    await tester.pumpWidget(_host(router));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/');
  });
}
