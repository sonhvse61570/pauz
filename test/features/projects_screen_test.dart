// test/features/projects_screen_test.dart
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/repositories/project_repository.dart';
import 'package:pauz/features/projects/projects_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  testWidgets('creates a project from the screen', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = ProjectRepository(db, resolveUserId: () async => 'u');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(repo),
          projectsProvider.overrideWith((ref) => repo.watchAll()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProjectsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('projects_add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('project_name_field')), 'Pauz');
    await tester.tap(find.byKey(const Key('project_save')));
    await tester.pumpAndSettle();

    expect(find.text('Pauz'), findsOneWidget);

    // Close DB so Drift stream timers fire before the framework checks invariants.
    await db.close();
    await tester.pump();
  });
}
