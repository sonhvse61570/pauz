import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pauz/app/router.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

// Regression for "back buttons don't go back": forward navigation now uses
// context.push (not context.go), so pushed routes are poppable. With go() the
// stack was replaced and canPop() was false — the back button had nowhere to go.
Widget _host(GoRouter router) => ProviderScope(
  overrides: [
    recentSnapshotsProvider.overrideWith((ref) => Stream.value(<Snapshot>[])),
    projectsProvider.overrideWith((ref) => Stream.value(<Project>[])),
  ],
  child: MaterialApp.router(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  ),
);

void main() {
  testWidgets('a pushed route is poppable and returns to home', (tester) async {
    final router = buildRouter(isOnboardingDone: () => true);
    await tester.pumpWidget(_host(router));
    await tester.pumpAndSettle();
    expect(router.canPop(), isFalse); // at root: nothing to pop

    router.push('/projects');
    await tester.pumpAndSettle();
    // The pushed screen is on top and there is now a back stack — with the old
    // context.go() this stack was replaced and canPop() stayed false.
    expect(find.byKey(const Key('projects_add')), findsOneWidget);
    expect(router.canPop(), isTrue);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projects_add')), findsNothing);
    expect(router.canPop(), isFalse); // back at home
  });
}
