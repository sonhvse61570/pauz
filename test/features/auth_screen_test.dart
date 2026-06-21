import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pauz/features/auth/auth_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';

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
}
