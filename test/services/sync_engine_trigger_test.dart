import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/project_remote.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  late AppDatabase db;
  late FakeSnapshotRemote remote;
  late SyncEngine engine;
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_trig_test');
    if (Hive.isBoxOpen('trig')) {
      box = Hive.box<String>('trig');
      await box.clear();
    } else {
      box = await Hive.openBox<String>('trig');
    }
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeSnapshotRemote();
    engine = SyncEngine(
      db: db,
      remote: remote,
      projectRemote: FakeProjectRemote(),
      settingsBox: box,
    );
  });

  tearDown(() async {
    await db.close();
    await box.clear();
  });

  test('syncNow pushes local then pulls remote', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'local',
        userId: 'u',
        task: 'L',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    await db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'insert',
        syncTableName: 'snapshots',
        rowId: 'local',
        payload: '{}',
        createdAt: 1,
      ),
    );
    await remote.upsert(
      const RemoteSnapshot(
        id: 'remote',
        userId: 'u',
        task: 'R',
        tags: [],
        linksJson: '[]',
        status: 'active',
        createdAt: 1,
        updatedAt: 5,
      ),
    );

    await engine.syncNow('u');

    expect(remote.store.containsKey('local'), isTrue); // pushed
    expect(await db.getSnapshotById('remote'), isNotNull); // pulled
  });
}
