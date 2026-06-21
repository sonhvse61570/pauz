// test/features/timeline_project_filter_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/timeline_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Snapshot snap(String id, String task, {String? projectId}) => Snapshot(
  id: id,
  userId: 'u',
  task: task,
  projectId: projectId,
  tags: '[]',
  links: '[]',
  status: 'active',
  createdAt: 1,
  updatedAt: 1,
  resumedAt: null,
  isSynced: false,
);

void main() {
  testWidgets('selecting a project filter hides other snapshots', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allSnapshotsProvider.overrideWith(
            (ref) => Stream.value([
              snap('a', 'InProj', projectId: 'p1'),
              snap('b', 'NoProj'),
            ]),
          ),
          projectFilterProvider.overrideWith(() {
            final n = ProjectFilterNotifier();
            return n;
          }),
          // No projects needed for filter row (no names to display in dropdown,
          // but the filter still works on IDs).
          projectsProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TimelineScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Both visible with no filter.
    expect(find.text('InProj'), findsOneWidget);
    expect(find.text('NoProj'), findsOneWidget);

    // Set the project filter to 'p1' via the notifier, accessed through
    // ProviderScope.containerOf so we don't need a direct container reference.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TimelineScreen)),
    );
    container.read(projectFilterProvider.notifier).set('p1');
    await tester.pumpAndSettle();

    // Only the snapshot belonging to p1 should be visible.
    expect(find.text('InProj'), findsOneWidget);
    expect(find.text('NoProj'), findsNothing);
  });
}
