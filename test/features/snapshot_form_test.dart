import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Widget _host(Widget child) => ProviderScope(
  overrides: [
    projectsProvider.overrideWith((ref) => Stream.value(<Project>[])),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('save disabled until task entered, then fires draft', (
    tester,
  ) async {
    SnapshotDraft? saved;
    await tester.pumpWidget(_host(SnapshotForm(onSave: (d) => saved = d)));
    await tester.pumpAndSettle();

    // save_snapshot is at the bottom of the ListView — scroll it into view
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();

    final saveButton = find.byKey(const Key('save_snapshot'));
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

    // Scroll back up to type in the task field
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pump();

    await tester.enterText(
      find.byKey(const Key('field_task')),
      'Refactor auth',
    );
    await tester.pump();

    // Scroll down again to find the save button
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();

    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);

    await tester.tap(saveButton);
    await tester.pump();
    expect(saved?.task, 'Refactor auth');
  });
}
