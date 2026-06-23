import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/converters.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/link_preview_service.dart';
import 'package:pauz/shared/widgets/primary_cta.dart';

Widget _host(Widget child, {LinkPreviewService? preview}) => ProviderScope(
  overrides: [
    projectsProvider.overrideWith((ref) => Stream.value(<Project>[])),
    if (preview != null) linkPreviewServiceProvider.overrideWithValue(preview),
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
    expect(tester.widget<PrimaryCta>(saveButton).onPressed, isNull);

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

    expect(tester.widget<PrimaryCta>(saveButton).onPressed, isNotNull);

    await tester.tap(saveButton);
    await tester.pump();
    expect(saved?.task, 'Refactor auth');
  });

  testWidgets('seeds fields from initial draft', (tester) async {
    await tester.pumpWidget(
      _host(
        SnapshotForm(
          initial: const SnapshotDraft(task: 'T', progress: 'P', nextStep: 'N'),
          onSave: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('T'), findsOneWidget);
    expect(find.text('P'), findsOneWidget);
    expect(find.text('N'), findsOneWidget);
  });

  testWidgets('emits links and drops empty-url rows', (tester) async {
    SnapshotDraft? saved;
    await tester.pumpWidget(
      _host(
        SnapshotForm(
          initial: const SnapshotDraft(
            task: 'T',
            links: [
              SnapshotLink(label: 'PR', url: 'https://x'),
              SnapshotLink(label: '', url: ''),
            ],
          ),
          onSave: (d) => saved = d,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save_snapshot')));
    await tester.pump();
    expect(saved!.links.length, 1);
    expect(saved!.links.single.url, 'https://x');
  });

  testWidgets('fetches title into an empty label via fake', (tester) async {
    await tester.pumpWidget(
      _host(
        SnapshotForm(
          initial: const SnapshotDraft(
            task: 'T',
            links: [SnapshotLink(label: '', url: 'https://x')],
          ),
          onSave: (_) {},
        ),
        preview: FakeLinkPreviewService('Fetched Title'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('link_url_0')));
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Fetched Title'), findsOneWidget);
  });
}
