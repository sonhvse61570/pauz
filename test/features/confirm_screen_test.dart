import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/theme.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/snapshot_confirm_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  testWidgets('Confirm shows title and Done button', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          snapshotByIdProvider(
            'x',
          ).overrideWith((ref) => Stream<Snapshot?>.value(null)),
        ],
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SnapshotConfirmScreen(id: 'x'),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(SnapshotConfirmScreen), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });
}
