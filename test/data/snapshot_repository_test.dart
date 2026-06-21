import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/local/device_user.dart';
import 'package:pauz/data/repositories/snapshot_repository.dart';

void main() {
  late AppDatabase db;
  late SnapshotRepository repo;

  setUp(() async {
    Hive.init('./.dart_tool/hive_repo_test');
    final box = await Hive.openBox<String>('settings_repo');
    db = AppDatabase(NativeDatabase.memory());
    final device = DeviceUser(box);
    repo = SnapshotRepository(
      db,
      resolveUserId: device.getOrCreateId,
      now: () => 5000,
    );
  });
  tearDown(() async {
    await db.close();
    await Hive.deleteFromDisk();
  });

  test('create stamps userId + timestamps and enqueues a sync row', () async {
    final id = await repo.create(task: 'Refactor auth', tags: ['Backend']);
    final row = await db.getSnapshotById(id);
    expect(row!.userId, isNotEmpty);
    expect(row.task, 'Refactor auth');
    expect(row.createdAt, 5000);
    expect(row.status, 'active');
    expect(row.isSynced, isFalse);
    final queue = await db.select(db.syncQueue).get();
    expect(queue, hasLength(1));
    expect(queue.single.operation, 'insert');
  });

  test('markResumed sets status + resumedAt and enqueues update', () async {
    final id = await repo.create(task: 'X');
    await repo.markResumed(id);
    final row = await db.getSnapshotById(id);
    expect(row!.status, 'resumed');
    expect(row.resumedAt, 5000);
    final queue = await db.select(db.syncQueue).get();
    expect(queue.map((q) => q.operation), containsAll(['insert', 'update']));
  });

  test('watchRecent emits inserted snapshots', () async {
    await repo.create(task: 'A');
    final rows = await repo.watchRecent().first;
    expect(rows.single.task, 'A');
  });

  test('create stamps the resolved (auth) user id', () async {
    final r = SnapshotRepository(
      db,
      resolveUserId: () async => 'auth-x',
      now: () => 7000,
    );
    final id = await r.create(task: 'T');
    final row = await db.getSnapshotById(id);
    expect(row!.userId, 'auth-x');
  });
}
