// lib/data/remote/project_remote.dart
class RemoteProject {
  const RemoteProject({
    required this.id,
    required this.userId,
    required this.name,
    this.color = '#534AB7',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String color;
  final int createdAt;
  final int updatedAt;
}

abstract class ProjectRemote {
  Future<void> upsert(RemoteProject p);
  Future<void> deleteById(String id);
  Future<List<RemoteProject>> fetchUpdatedSince(int sinceMillis, String userId);
}

class FakeProjectRemote implements ProjectRemote {
  final Map<String, RemoteProject> store = {};
  final List<RemoteProject> upserts = [];
  bool throwOnUpsert = false;

  @override
  Future<void> upsert(RemoteProject p) async {
    if (throwOnUpsert) throw Exception('network');
    store[p.id] = p;
    upserts.add(p);
  }

  @override
  Future<void> deleteById(String id) async => store.remove(id);

  @override
  Future<List<RemoteProject>> fetchUpdatedSince(
    int sinceMillis,
    String userId,
  ) async {
    return store.values
        .where((p) => p.userId == userId && p.updatedAt > sinceMillis)
        .toList();
  }
}
