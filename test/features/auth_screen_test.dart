import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pauz/features/auth/auth_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

User _fakeUser() => User(
  id: 'u1',
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: DateTime.utc(2026).toIso8601String(),
);

void main() {
  testWidgets('auth screen shows Google sign-in (Apple deferred)', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AuthScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth_google')), findsOneWidget);
    // Apple Sign In is intentionally deferred (no Apple Developer account yet).
    expect(find.byKey(const Key('auth_apple')), findsNothing);
  });

  testWidgets('pops back to the previous screen once sign-in succeeds', (
    tester,
  ) async {
    final authStream = StreamController<User?>.broadcast();
    addTearDown(authStream.close);

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (c, s) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(path: '/auth', builder: (c, s) => const AuthScreen()),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authStateProvider.overrideWith((ref) => authStream.stream)],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    router.push('/auth');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth_google')), findsOneWidget);
    expect(find.text('HOME'), findsNothing);

    // Sign-in completes: the auth stream emits a signed-in user.
    authStream.add(_fakeUser());
    await tester.pumpAndSettle();

    // The auth screen should pop back to where it was opened from.
    expect(find.byKey(const Key('auth_google')), findsNothing);
    expect(find.text('HOME'), findsOneWidget);
  });
}
