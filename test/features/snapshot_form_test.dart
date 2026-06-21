import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('save disabled until task entered, then fires draft', (
    tester,
  ) async {
    SnapshotDraft? saved;
    await tester.pumpWidget(_host(SnapshotForm(onSave: (d) => saved = d)));
    await tester.pumpAndSettle();

    final saveButton = find.byKey(const Key('save_snapshot'));
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('field_task')),
      'Refactor auth',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);

    await tester.tap(saveButton);
    await tester.pump();
    expect(saved?.task, 'Refactor auth');
  });
}
