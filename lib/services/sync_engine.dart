import 'package:hive/hive.dart';

import '../data/local/converters.dart';
import '../data/local/database.dart';
import '../data/remote/snapshot_remote.dart';

class SyncEngine {
  SyncEngine({
    required this._db,
    required this._remote,
    required Box<String> settingsBox,
    int Function()? now,
  }) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch) {
    // settingsBox and _now are reserved for Phase 2 pull/watermark
  }

  final AppDatabase _db;
  final SnapshotRemote _remote;
  // ignore: unused_field — used by Phase 2 pull/watermark
  final int Function() _now;

  RemoteSnapshot _toRemote(Snapshot s) => RemoteSnapshot(
        id: s.id,
        userId: s.userId,
        task: s.task,
        progress: s.progress,
        nextStep: s.nextStep,
        projectId: s.projectId,
        tags: decodeTags(s.tags),
        linksJson: s.links,
        status: s.status,
        createdAt: s.createdAt,
        updatedAt: s.updatedAt,
        resumedAt: s.resumedAt,
      );

  /// Drains the sync queue oldest-first. Stops on the first failure so order
  /// is preserved and the failed op is retried on the next trigger.
  Future<void> pushPending() async {
    final ops = await _db.getPendingSyncOps();
    for (final op in ops) {
      try {
        if (op.operation == 'delete') {
          await _remote.deleteById(op.rowId);
        } else {
          final row = await _db.getSnapshotById(op.rowId);
          if (row != null) await _remote.upsert(_toRemote(row));
        }
        if (op.operation != 'delete') await _db.markSnapshotSynced(op.rowId);
        await _db.deleteSyncOp(op.id);
      } catch (_) {
        return; // keep this and subsequent ops queued; retry later
      }
    }
  }
}
