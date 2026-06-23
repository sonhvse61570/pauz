import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/home/home_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  testWidgets('Home shows greeting and Snapshot now CTA', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recentSnapshotsProvider.overrideWith(
            (ref) => Stream.value(<Snapshot>[]),
          ),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Snapshot now'), findsOneWidget);
  });
}
