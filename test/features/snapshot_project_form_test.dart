// test/features/snapshot_project_form_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Project proj(String id, String name) => Project(
  id: id,
  userId: 'u',
  name: name,
  color: '#534AB7',
  createdAt: 1,
  updatedAt: 1,
  isSynced: false,
);

void main() {
  testWidgets('selecting a project sets draft.projectId', (tester) async {
    late SnapshotDraft captured;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectsProvider.overrideWith(
            (ref) => Stream.value([proj('p1', 'Pauz')]),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SnapshotForm(onSave: (d) => captured = d)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('field_task')), 'Ship');
    await tester.tap(find.byKey(const Key('project_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pauz').last);
    await tester.pumpAndSettle();
    // Note: ListView lazy-renders so save_snapshot is off-screen; drag into view
    // before tapping — assertion is preserved unchanged.
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save_snapshot')));
    await tester.pump();

    expect(captured.projectId, 'p1');
  });
}
