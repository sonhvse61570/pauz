import '../data/local/database.dart';
import '../data/local/device_user.dart';

class RestampService {
  RestampService({
    required this.db,
    required this.deviceUser,
    int Function()? now,
  }) : _now = now ?? _defaultNow;

  static int _defaultNow() => DateTime.now().millisecondsSinceEpoch;

  final AppDatabase db;
  final DeviceUser deviceUser;
  final int Function() _now;

  /// Re-stamps device-owned snapshots to [authUserId] and queues them for push.
  /// Runs on every login. Idempotent-by-data: returns 0 when no device rows remain.
  Future<int> restampIfNeeded(String authUserId) async {
    final deviceId = await deviceUser.getOrCreateId();
    final ts = _now();
    final affected = await db.getPendingRestampRows(deviceId);
    final count = await db.restampUserId(deviceId, authUserId, ts);
    for (final id in affected) {
      await db.enqueue(
        SyncQueueCompanion.insert(
          operation: 'update',
          syncTableName: 'snapshots',
          rowId: id,
          payload: '{}',
          createdAt: ts,
        ),
      );
    }
    return count;
  }
}
