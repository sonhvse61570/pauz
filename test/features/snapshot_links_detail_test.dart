// test/features/snapshot_links_detail_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/snapshot_detail_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Snapshot withLinks(String linksJson) => Snapshot(
  id: 'x',
  userId: 'u',
  task: 'Task',
  tags: '[]',
  links: linksJson,
  status: 'active',
  createdAt: 1000,
  updatedAt: 1000,
  resumedAt: null,
  isSynced: false,
);

void main() {
  testWidgets('renders link tiles and launches on tap', (tester) async {
    final launched = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          snapshotByIdProvider('x').overrideWith(
            (ref) => Stream.value(
              withLinks('[{"label":"PR","url":"https://x/pr"}]'),
            ),
          ),
          launchUrlProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SnapshotDetailScreen(id: 'x'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PR'), findsOneWidget);
    await tester.tap(find.byKey(const Key('link_https://x/pr')));
    await tester.pump();
    expect(launched, [Uri.parse('https://x/pr')]);
  });

  testWidgets('shows an error snackbar when the launch fails', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          snapshotByIdProvider('x').overrideWith(
            (ref) => Stream.value(
              withLinks('[{"label":"PR","url":"https://x/pr"}]'),
            ),
          ),
          launchUrlProvider.overrideWithValue((uri) async => false),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SnapshotDetailScreen(id: 'x'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('link_https://x/pr')));
    await tester.pump();
    expect(find.text("Couldn't open this link."), findsOneWidget);
  });
}
