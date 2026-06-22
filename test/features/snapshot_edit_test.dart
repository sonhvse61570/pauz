import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/snapshot_detail_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Snapshot _snap(String status) => Snapshot(
  id: 'x',
  userId: 'u',
  task: 'Task',
  tags: '[]',
  links: '[]',
  status: status,
  createdAt: 1000,
  updatedAt: 1000,
  resumedAt: null,
  isSynced: false,
);

Widget _detail(String status) => ProviderScope(
  overrides: [
    snapshotByIdProvider(
      'x',
    ).overrideWith((ref) => Stream.value(_snap(status))),
  ],
  child: const MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: SnapshotDetailScreen(id: 'x'),
  ),
);

void main() {
  testWidgets('shows the edit affordance for an active snapshot', (
    tester,
  ) async {
    await tester.pumpWidget(_detail('active'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit_snapshot')), findsOneWidget);
  });

  testWidgets('hides the edit affordance for a resumed snapshot', (
    tester,
  ) async {
    await tester.pumpWidget(_detail('resumed'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit_snapshot')), findsNothing);
  });
}
