import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/converters.dart';
import '../local/database.dart';

class SnapshotRepository {
  SnapshotRepository(
    this._db, {
    required this._resolveUserId,
    int Function()? now,
  }) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final Future<String> Function() _resolveUserId;
  final int Function() _now;
  static const _uuid = Uuid();

  Future<String> create({
    required String task,
    String? progress,
    String? nextStep,
    List<String> tags = const [],
    List<SnapshotLink> links = const [],
    String? projectId,
  }) async {
    final id = _uuid.v4();
    // Phase 2: re-stamp this userId from the device UUID to the real auth.uid()
    // on first login before the initial sync push (see spec §4.2 / §10).
    final userId = await _resolveUserId();
    final ts = _now();
    await _db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: id,
        userId: userId,
        task: task,
        progress: Value(progress),
        nextStep: Value(nextStep),
        tags: Value(encodeTags(tags)),
        links: Value(encodeLinks(links)),
        projectId: Value(projectId),
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    await _db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'insert',
        syncTableName: 'snapshots',
        rowId: id,
        payload: '{}',
        createdAt: ts,
      ),
    );
    return id;
  }

  Future<void> markResumed(String id) async {
    final existing = await _db.getSnapshotById(id);
    if (existing == null) return;
    final ts = _now();
    await _db.updateSnapshotRow(
      existing
          .copyWith(status: 'resumed', resumedAt: Value(ts), updatedAt: ts)
          .toCompanion(true),
    );
    await _db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'update',
        syncTableName: 'snapshots',
        rowId: id,
        payload: '{}',
        createdAt: ts,
      ),
    );
  }

  Future<void> update({
    required String id,
    required String task,
    String? progress,
    String? nextStep,
    List<SnapshotLink> links = const [],
  }) async {
    final existing = await _db.getSnapshotById(id);
    if (existing == null) return;
    final ts = _now();
    await _db.updateSnapshotRow(
      existing
          .copyWith(
            task: task,
            progress: Value(progress),
            nextStep: Value(nextStep),
            links: encodeLinks(links),
            updatedAt: ts,
          )
          .toCompanion(true),
    );
    await _db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'update',
        syncTableName: 'snapshots',
        rowId: id,
        payload: '{}',
        createdAt: ts,
      ),
    );
  }

  Stream<List<Snapshot>> watchRecent() => _db.watchRecentSnapshots();
  Stream<List<Snapshot>> watchAll() => _db.watchAllSnapshots();
  Stream<Snapshot?> watchById(String id) => _db.watchSnapshotById(id);
}
