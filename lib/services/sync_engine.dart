// ignore_for_file: prefer_initializing_formals
import 'package:drift/drift.dart' show Value;
import 'package:hive/hive.dart';
import '../data/local/converters.dart';
import '../data/local/database.dart';
import '../data/remote/project_remote.dart';
import '../data/remote/snapshot_remote.dart';

const _watermarkKey = 'sync_watermark';
const _projectsWatermarkKey = 'projects_watermark';

class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required SnapshotRemote remote,
    required ProjectRemote projectRemote,
    required Box<String> settingsBox,
  }) : _db = db,
       _remote = remote,
       _projectRemote = projectRemote,
       _box = settingsBox;

  final AppDatabase _db;
  final SnapshotRemote _remote;
  final ProjectRemote _projectRemote;
  final Box<String> _box;

  // ── watermark ──────────────────────────────────────────────────────────────

  int get watermark => int.tryParse(_box.get(_watermarkKey) ?? '0') ?? 0;
  set watermark(int v) => _box.put(_watermarkKey, v.toString());

  int get projectsWatermark =>
      int.tryParse(_box.get(_projectsWatermarkKey) ?? '0') ?? 0;
  set projectsWatermark(int v) => _box.put(_projectsWatermarkKey, v.toString());

  // ── push ───────────────────────────────────────────────────────────────────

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

  RemoteProject _projectToRemote(Project p) => RemoteProject(
    id: p.id,
    userId: p.userId,
    name: p.name,
    color: p.color,
    createdAt: p.createdAt,
    updatedAt: p.updatedAt,
  );

  ProjectsCompanion _projectFromRemote(RemoteProject r) =>
      ProjectsCompanion.insert(
        id: r.id,
        userId: r.userId,
        name: r.name,
        color: Value(r.color),
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        isSynced: const Value(true),
      );

  /// Drains the sync queue oldest-first. Stops on the first failure so order
  /// is preserved and the failed op is retried on the next trigger.
  Future<void> pushPending() async {
    final ops = await _db.getPendingSyncOps();
    for (final op in ops) {
      try {
        if (op.syncTableName == 'projects') {
          if (op.operation == 'delete') {
            await _projectRemote.deleteById(op.rowId);
          } else {
            final row = await _db.getProjectById(op.rowId);
            if (row != null) {
              await _projectRemote.upsert(_projectToRemote(row));
              await _db.markProjectSynced(op.rowId);
            }
          }
        } else {
          if (op.operation == 'delete') {
            await _remote.deleteById(op.rowId);
          } else {
            final row = await _db.getSnapshotById(op.rowId);
            if (row != null) await _remote.upsert(_toRemote(row));
          }
          if (op.operation != 'delete') await _db.markSnapshotSynced(op.rowId);
        }
        await _db.deleteSyncOp(op.id);
      } catch (_) {
        return; // keep this and subsequent ops queued; retry later
      }
    }
  }

  // ── pull ───────────────────────────────────────────────────────────────────

  SnapshotsCompanion _fromRemote(RemoteSnapshot r) => SnapshotsCompanion.insert(
    id: r.id,
    userId: r.userId,
    task: r.task,
    progress: Value(r.progress),
    nextStep: Value(r.nextStep),
    projectId: Value(r.projectId),
    tags: Value(encodeTags(r.tags)),
    links: Value(r.linksJson),
    status: Value(r.status),
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
    resumedAt: Value(r.resumedAt),
    isSynced: const Value(true),
  );

  Future<void> syncNow(String userId) async {
    await pushPending();
    await pullProjectsSince(userId);
    await pullSince(userId);
  }

  Future<void> pullSince(String userId) async {
    final remotes = await _remote.fetchUpdatedSince(watermark, userId);
    var maxSeen = watermark;
    for (final r in remotes) {
      final local = await _db.getSnapshotById(r.id);
      if (remoteWins(r.updatedAt, local?.updatedAt ?? -1)) {
        await _db.upsertSnapshotFromRemote(_fromRemote(r));
      }
      if (r.updatedAt > maxSeen) maxSeen = r.updatedAt;
    }
    watermark = maxSeen;
  }

  Future<void> pullProjectsSince(String userId) async {
    final remotes = await _projectRemote.fetchUpdatedSince(
      projectsWatermark,
      userId,
    );
    var maxSeen = projectsWatermark;
    for (final r in remotes) {
      final local = await _db.getProjectById(r.id);
      if (remoteWins(r.updatedAt, local?.updatedAt ?? -1)) {
        await _db.upsertProjectFromRemote(_projectFromRemote(r));
      }
      if (r.updatedAt > maxSeen) maxSeen = r.updatedAt;
    }
    projectsWatermark = maxSeen;
  }
}
