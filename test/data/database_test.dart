import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('insert then watchRecent emits the row', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 's1',
        userId: 'u1',
        task: 'Write tests',
        createdAt: 100,
        updatedAt: 100,
      ),
    );
    final rows = await db.watchRecentSnapshots().first;
    expect(rows.single.task, 'Write tests');
  });

  test('watchRecent orders by createdAt desc', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'a',
        userId: 'u1',
        task: 'old',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'b',
        userId: 'u1',
        task: 'new',
        createdAt: 2,
        updatedAt: 2,
      ),
    );
    final rows = await db.watchRecentSnapshots().first;
    expect(rows.map((r) => r.id).toList(), ['b', 'a']);
  });

  test('enqueue inserts a sync_queue row', () async {
    await db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'insert',
        syncTableName: 'snapshots',
        rowId: 's1',
        payload: '{}',
        createdAt: 100,
      ),
    );
    final count = await db.select(db.syncQueue).get();
    expect(count, hasLength(1));
  });

  test(
    'getPendingSyncOps returns queued ops; deleteSyncOp removes one',
    () async {
      await db.enqueue(
        SyncQueueCompanion.insert(
          operation: 'insert',
          syncTableName: 'snapshots',
          rowId: 'a',
          payload: '{}',
          createdAt: 1,
        ),
      );
      final ops = await db.getPendingSyncOps();
      expect(ops, hasLength(1));
      await db.deleteSyncOp(ops.first.id);
      expect(await db.getPendingSyncOps(), isEmpty);
    },
  );

  test('markSnapshotSynced flips isSynced', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 's',
        userId: 'u',
        task: 't',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    await db.markSnapshotSynced('s');
    expect((await db.getSnapshotById('s'))!.isSynced, isTrue);
  });

  test('upsertSnapshotFromRemote inserts then replaces by id', () async {
    await db.upsertSnapshotFromRemote(
      SnapshotsCompanion.insert(
        id: 'r',
        userId: 'u',
        task: 'first',
        createdAt: 1,
        updatedAt: 1,
        isSynced: const Value(true),
      ),
    );
    await db.upsertSnapshotFromRemote(
      SnapshotsCompanion.insert(
        id: 'r',
        userId: 'u',
        task: 'second',
        createdAt: 1,
        updatedAt: 2,
        isSynced: const Value(true),
      ),
    );
    final row = await db.getSnapshotById('r');
    expect(row!.task, 'second');
  });

  test('restampUserId rewrites device rows to auth id', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'x',
        userId: 'device-1',
        task: 't',
        createdAt: 1,
        updatedAt: 1,
        isSynced: const Value(true),
      ),
    );
    final n = await db.restampUserId('device-1', 'auth-1', 9000);
    expect(n, 1);
    final row = await db.getSnapshotById('x');
    expect(row!.userId, 'auth-1');
    expect(row.updatedAt, 9000);
    expect(row.isSynced, isFalse);
  });
}
