import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/data/remote/project_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  late AppDatabase db;
  late FakeSnapshotRemote remote;
  late SyncEngine engine;
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_test');
    if (Hive.isBoxOpen('sync_pull')) {
      box = Hive.box<String>('sync_pull');
      await box.clear();
    } else {
      box = await Hive.openBox<String>('sync_pull');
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

  test('pull inserts new remote rows and advances watermark', () async {
    await remote.upsert(
      const RemoteSnapshot(
        id: 'r1',
        userId: 'u',
        task: 'remote',
        tags: [],
        linksJson: '[]',
        status: 'active',
        createdAt: 1,
        updatedAt: 50,
      ),
    );
    await engine.pullSince('u');
    expect((await db.getSnapshotById('r1'))!.task, 'remote');
    expect(engine.watermark, 50);
  });

  test('pull respects last-write-wins (older remote ignored)', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'r2',
        userId: 'u',
        task: 'local-new',
        createdAt: 1,
        updatedAt: 80,
      ),
    );
    await remote.upsert(
      const RemoteSnapshot(
        id: 'r2',
        userId: 'u',
        task: 'remote-old',
        tags: [],
        linksJson: '[]',
        status: 'active',
        createdAt: 1,
        updatedAt: 30,
      ),
    );
    await engine.pullSince('u');
    expect((await db.getSnapshotById('r2'))!.task, 'local-new');
  });

  test('pull applies newer remote over older local', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'r3',
        userId: 'u',
        task: 'local-old',
        createdAt: 1,
        updatedAt: 10,
      ),
    );
    await remote.upsert(
      const RemoteSnapshot(
        id: 'r3',
        userId: 'u',
        task: 'remote-new',
        tags: [],
        linksJson: '[]',
        status: 'active',
        createdAt: 1,
        updatedAt: 90,
      ),
    );
    await engine.pullSince('u');
    expect((await db.getSnapshotById('r3'))!.task, 'remote-new');
  });
}
