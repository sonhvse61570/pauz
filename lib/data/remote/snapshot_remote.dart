class RemoteSnapshot {
  const RemoteSnapshot({
    required this.id,
    required this.userId,
    required this.task,
    this.progress,
    this.nextStep,
    this.projectId,
    this.tags = const [],
    this.linksJson = '[]',
    this.status = 'active',
    required this.createdAt,
    required this.updatedAt,
    this.resumedAt,
  });

  final String id;
  final String userId;
  final String task;
  final String? progress;
  final String? nextStep;
  final String? projectId;
  final List<String> tags;
  final String linksJson;
  final String status;
  final int createdAt;
  final int updatedAt;
  final int? resumedAt;
}

abstract class SnapshotRemote {
  Future<void> upsert(RemoteSnapshot s);
  Future<void> deleteById(String id);
  Future<List<RemoteSnapshot>> fetchUpdatedSince(
    int sinceMillis,
    String userId,
  );
}

/// Last-write-wins: remote replaces local only when strictly newer.
bool remoteWins(int remoteUpdatedAt, int localUpdatedAt) =>
    remoteUpdatedAt > localUpdatedAt;

class FakeSnapshotRemote implements SnapshotRemote {
  final Map<String, RemoteSnapshot> store = {};
  final List<RemoteSnapshot> upserts = [];
  bool throwOnUpsert = false;

  @override
  Future<void> upsert(RemoteSnapshot s) async {
    if (throwOnUpsert) throw Exception('network');
    store[s.id] = s;
    upserts.add(s);
  }

  @override
  Future<void> deleteById(String id) async {
    store.remove(id);
  }

  @override
  Future<List<RemoteSnapshot>> fetchUpdatedSince(
    int sinceMillis,
    String userId,
  ) async {
    return store.values
        .where((s) => s.userId == userId && s.updatedAt > sinceMillis)
        .toList();
  }
}
