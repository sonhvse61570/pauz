// test/features/snapshot_links_form_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/converters.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Future<SnapshotDraft> _fillAndSave(
  WidgetTester tester, {
  required String task,
  List<({String label, String url})> links = const [],
}) async {
  late SnapshotDraft captured;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        projectsProvider.overrideWith((ref) => Stream.value(<Project>[])),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SnapshotForm(onSave: (d) => captured = d)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('field_task')), task);
  for (var i = 0; i < links.length; i++) {
    await tester.tap(find.byKey(const Key('add_link')));
    await tester.pump();
    await tester.enterText(find.byKey(Key('link_label_$i')), links[i].label);
    await tester.enterText(find.byKey(Key('link_url_$i')), links[i].url);
  }
  // save_snapshot is at the bottom of the ListView — scroll it into view
  await tester.drag(find.byType(ListView).first, const Offset(0, -500));
  await tester.pump();
  await tester.tap(find.byKey(const Key('save_snapshot')));
  await tester.pump();
  return captured;
}

void main() {
  testWidgets('a filled link row is captured in the draft', (tester) async {
    final d = await _fillAndSave(
      tester,
      task: 'Ship it',
      links: [(label: 'PR', url: 'https://x/pr/1')],
    );
    expect(d.links, [const SnapshotLink(label: 'PR', url: 'https://x/pr/1')]);
  });

  testWidgets('an empty-url row is dropped', (tester) async {
    final d = await _fillAndSave(
      tester,
      task: 'T',
      links: [(label: 'lonely', url: '')],
    );
    expect(d.links, isEmpty);
  });

  testWidgets('an empty label falls back to the url', (tester) async {
    final d = await _fillAndSave(
      tester,
      task: 'T',
      links: [(label: '', url: 'https://x')],
    );
    expect(d.links, [const SnapshotLink(label: 'https://x', url: 'https://x')]);
  });
}
