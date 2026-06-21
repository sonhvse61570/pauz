// lib/data/remote/supabase_project_remote.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'project_remote.dart';

class SupabaseProjectRemote implements ProjectRemote {
  SupabaseProjectRemote(this._client);
  final SupabaseClient _client;

  static const _table = 'projects';

  String _iso(int millis) => DateTime.fromMillisecondsSinceEpoch(
    millis,
    isUtc: true,
  ).toIso8601String();
  int _millis(String iso) => DateTime.parse(iso).millisecondsSinceEpoch;

  Map<String, dynamic> _toRow(RemoteProject p) => {
    'id': p.id,
    'user_id': p.userId,
    'name': p.name,
    'color': p.color,
    'created_at': _iso(p.createdAt),
    'updated_at': _iso(p.updatedAt),
  };

  RemoteProject _fromRow(Map<String, dynamic> r) => RemoteProject(
    id: r['id'] as String,
    userId: r['user_id'] as String,
    name: r['name'] as String,
    color: (r['color'] as String?) ?? '#534AB7',
    createdAt: _millis(r['created_at'] as String),
    updatedAt: _millis(r['updated_at'] as String),
  );

  @override
  Future<void> upsert(RemoteProject p) =>
      _client.from(_table).upsert(_toRow(p));

  @override
  Future<void> deleteById(String id) =>
      _client.from(_table).delete().eq('id', id);

  @override
  Future<List<RemoteProject>> fetchUpdatedSince(
    int sinceMillis,
    String userId,
  ) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .gt('updated_at', _iso(sinceMillis));
    return (rows as List)
        .map((r) => _fromRow(r as Map<String, dynamic>))
        .toList();
  }
}
