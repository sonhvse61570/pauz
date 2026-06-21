// test/services/sync_engine_projects_test.dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/remote/project_remote.dart';
import 'package:pauz/data/remote/snapshot_remote.dart';
import 'package:pauz/services/sync_engine.dart';

void main() {
  late AppDatabase db;
  late Box<String> box;
  late FakeSnapshotRemote snapRemote;
  late FakeProjectRemote projRemote;
  late SyncEngine engine;

  setUp(() async {
    Hive.init('./.dart_tool/hive_sync_proj_test');
    box = await Hive.openBox<String>('syncproj');
    await box.clear();
    db = AppDatabase(NativeDatabase.memory());
    snapRemote = FakeSnapshotRemote();
    projRemote = FakeProjectRemote();
    engine = SyncEngine(
      db: db,
      remote: snapRemote,
      projectRemote: projRemote,
      settingsBox: box,
    );
  });
  tearDown(() async {
    await db.close();
    await box.clear();
  });

  test('pushPending routes a project op to the project remote', () async {
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1',
        userId: 'u',
        name: 'A',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    await db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'insert',
        syncTableName: 'projects',
        rowId: 'p1',
        payload: '{}',
        createdAt: 1,
      ),
    );
    await engine.pushPending();
    expect(projRemote.upserts.map((p) => p.id), ['p1']);
    expect(snapRemote.upserts, isEmpty);
    expect(await db.getPendingSyncOps(), isEmpty);
  });

  test(
    'pullProjectsSince inserts remote projects and advances its watermark',
    () async {
      projRemote.store['p2'] = const RemoteProject(
        id: 'p2',
        userId: 'u',
        name: 'B',
        createdAt: 1,
        updatedAt: 50,
      );
      await engine.pullProjectsSince('u');
      expect((await db.getProjectById('p2'))?.name, 'B');
      expect(box.get('projects_watermark'), '50');
    },
  );
}
