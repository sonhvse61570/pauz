// test/data/wipe_export_db_test.dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  SnapshotsCompanion snap(String id) => SnapshotsCompanion.insert(
    id: id,
    userId: 'u1',
    task: 'task-$id',
    createdAt: 1,
    updatedAt: 1,
  );

  test('getAllSnapshots / getAllProjects return inserted rows', () async {
    await db.insertSnapshot(snap('a'));
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1',
        userId: 'u1',
        name: 'Proj',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    expect((await db.getAllSnapshots()).length, 1);
    expect((await db.getAllProjects()).length, 1);
  });

  test('wipe clears all tables', () async {
    await db.insertSnapshot(snap('a'));
    await db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'upsert',
        syncTableName: 'snapshots',
        rowId: 'a',
        payload: '{}',
        createdAt: 1,
      ),
    );
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1',
        userId: 'u1',
        name: 'Proj',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    await db.wipe();
    expect(await db.getAllSnapshots(), isEmpty);
    expect(await db.getAllProjects(), isEmpty);
    expect(await db.getPendingSyncOps(), isEmpty);
  });
}
