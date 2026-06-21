// lib/data/repositories/project_repository.dart
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/database.dart';

class ProjectRepository {
  ProjectRepository(
    this._db, {
    required this._resolveUserId,
    int Function()? now,
  }) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final Future<String> Function() _resolveUserId;
  final int Function() _now;
  static const _uuid = Uuid();

  Stream<List<Project>> watchAll() => _db.watchProjects();

  Future<String> create({
    required String name,
    String color = '#534AB7',
  }) async {
    final id = _uuid.v4();
    final userId = await _resolveUserId();
    final ts = _now();
    await _db.insertProject(
      ProjectsCompanion.insert(
        id: id,
        userId: userId,
        name: name,
        color: Value(color),
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    await _enqueue('insert', id, ts);
    return id;
  }

  Future<void> rename(String id, String name) async {
    final existing = await _db.getProjectById(id);
    if (existing == null) return;
    final ts = _now();
    await _db.updateProjectRow(
      existing
          .copyWith(name: name, updatedAt: ts, isSynced: false)
          .toCompanion(true),
    );
    await _enqueue('update', id, ts);
  }

  Future<void> delete(String id) async {
    final ts = _now();
    final affected = await _db.clearSnapshotsProject(id, ts);
    for (final snapId in affected) {
      await _db.enqueue(
        SyncQueueCompanion.insert(
          operation: 'update',
          syncTableName: 'snapshots',
          rowId: snapId,
          payload: '{}',
          createdAt: ts,
        ),
      );
    }
    await _db.deleteProjectRow(id);
    await _enqueue('delete', id, ts);
  }

  Future<void> _enqueue(String operation, String rowId, int ts) {
    return _db.enqueue(
      SyncQueueCompanion.insert(
        operation: operation,
        syncTableName: 'projects',
        rowId: rowId,
        payload: '{}',
        createdAt: ts,
      ),
    );
  }
}
