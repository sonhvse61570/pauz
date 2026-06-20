import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('insert then watchRecent emits the row', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 's1', userId: 'u1', task: 'Write tests',
      createdAt: 100, updatedAt: 100,
    ));
    final rows = await db.watchRecentSnapshots().first;
    expect(rows.single.task, 'Write tests');
  });

  test('watchRecent orders by createdAt desc', () async {
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'a', userId: 'u1', task: 'old', createdAt: 1, updatedAt: 1));
    await db.insertSnapshot(SnapshotsCompanion.insert(
      id: 'b', userId: 'u1', task: 'new', createdAt: 2, updatedAt: 2));
    final rows = await db.watchRecentSnapshots().first;
    expect(rows.map((r) => r.id).toList(), ['b', 'a']);
  });

  test('enqueue inserts a sync_queue row', () async {
    await db.enqueue(SyncQueueCompanion.insert(
      operation: 'insert', syncTableName: 'snapshots', rowId: 's1',
      payload: '{}', createdAt: 100));
    final count = await db.select(db.syncQueue).get();
    expect(count, hasLength(1));
  });
}
