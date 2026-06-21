import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  ProjectsCompanion proj(String id, String name) => ProjectsCompanion.insert(
    id: id,
    userId: 'u',
    name: name,
    createdAt: 1,
    updatedAt: 1,
  );

  test('insert + getProjectById round-trips', () async {
    await db.insertProject(proj('p1', 'A'));
    expect((await db.getProjectById('p1'))?.name, 'A');
  });

  test(
    'clearSnapshotsProject nulls projectId and returns affected ids',
    () async {
      await db.insertSnapshot(
        SnapshotsCompanion.insert(
          id: 's1',
          userId: 'u',
          task: 't',
          projectId: const Value('p1'),
          createdAt: 1,
          updatedAt: 1,
        ),
      );
      final ids = await db.clearSnapshotsProject('p1', 9000);
      expect(ids, ['s1']);
      final s = await db.getSnapshotById('s1');
      expect(s?.projectId, isNull);
      expect(s?.updatedAt, 9000);
      expect(s?.isSynced, isFalse);
    },
  );
}
