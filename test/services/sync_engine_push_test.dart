import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  late AppDatabase db;
  late FakeSnapshotRemote remote;
  late SyncEngine engine;
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_push_test');
    box = await Hive.openBox<String>('sync_push');
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeSnapshotRemote();
    engine = SyncEngine(db: db, remote: remote, settingsBox: box, now: () => 100);
  });
  tearDown(() async {
    await db.close();
    await Hive.deleteFromDisk();
  });

  Future<void> seedInsert(String id) async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: id, userId: 'u', task: 'T', createdAt: 1, updatedAt: 1));
    await db.enqueue(SyncQueueCompanion.insert(
      operation: 'insert', syncTableName: 'snapshots', rowId: id,
      payload: '{}', createdAt: 1));
  }

  test('pushPending upserts queued snapshots and clears the queue', () async {
    await seedInsert('a');
    await engine.pushPending();
    expect(remote.upserts.single.id, 'a');
    expect(await db.getPendingSyncOps(), isEmpty);
    expect((await db.getSnapshotById('a'))!.isSynced, isTrue);
  });

  test('pushPending leaves op queued on remote failure', () async {
    await seedInsert('b');
    remote.throwOnUpsert = true;
    await engine.pushPending();
    expect(await db.getPendingSyncOps(), hasLength(1));
    expect((await db.getSnapshotById('b'))!.isSynced, isFalse);
  });
}
