// test/data/project_repository_test.dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/repositories/project_repository.dart';

void main() {
  late AppDatabase db;
  late ProjectRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ProjectRepository(
      db,
      resolveUserId: () async => 'u',
      now: () => 100,
    );
  });
  tearDown(() => db.close());

  test('create stores a project and enqueues a project insert', () async {
    final id = await repo.create(name: 'Pauz');
    expect((await db.getProjectById(id))?.userId, 'u');
    final ops = await db.getPendingSyncOps();
    expect(ops.single.syncTableName, 'projects');
    expect(ops.single.operation, 'insert');
    expect(ops.single.rowId, id);
  });

  test(
    'delete nulls assigned snapshots and enqueues project delete + snapshot updates',
    () async {
      final id = await repo.create(name: 'P');
      await db.insertSnapshot(
        SnapshotsCompanion.insert(
          id: 's1',
          userId: 'u',
          task: 't',
          projectId: Value(id),
          createdAt: 1,
          updatedAt: 1,
        ),
      );
      await repo.delete(id);

      expect(await db.getProjectById(id), isNull);
      expect((await db.getSnapshotById('s1'))?.projectId, isNull);
      final ops = await db.getPendingSyncOps();
      expect(
        ops.any(
          (o) =>
              o.syncTableName == 'projects' &&
              o.operation == 'delete' &&
              o.rowId == id,
        ),
        isTrue,
      );
      expect(
        ops.any((o) => o.syncTableName == 'snapshots' && o.rowId == 's1'),
        isTrue,
      );
    },
  );
}
