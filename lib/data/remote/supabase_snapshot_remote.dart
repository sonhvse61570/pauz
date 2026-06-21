import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'snapshot_remote.dart';

class SupabaseSnapshotRemote implements SnapshotRemote {
  SupabaseSnapshotRemote(this._client);
  final SupabaseClient _client;

  static const _table = 'snapshots';

  String _iso(int millis) =>
      DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toIso8601String();
  int _millis(String iso) => DateTime.parse(iso).millisecondsSinceEpoch;

  Map<String, dynamic> _toRow(RemoteSnapshot s) => {
        'id': s.id,
        'user_id': s.userId,
        'project_id': s.projectId,
        'task': s.task,
        'progress': s.progress,
        'next_step': s.nextStep,
        'tags': s.tags,
        'links': jsonDecode(s.linksJson),
        'status': s.status,
        'created_at': _iso(s.createdAt),
        'updated_at': _iso(s.updatedAt),
        'resumed_at': s.resumedAt == null ? null : _iso(s.resumedAt!),
      };

  RemoteSnapshot _fromRow(Map<String, dynamic> r) => RemoteSnapshot(
        id: r['id'] as String,
        userId: r['user_id'] as String,
        projectId: r['project_id'] as String?,
        task: r['task'] as String,
        progress: r['progress'] as String?,
        nextStep: r['next_step'] as String?,
        tags: (r['tags'] as List?)?.cast<String>() ?? const [],
        linksJson: jsonEncode(r['links'] ?? []),
        status: (r['status'] as String?) ?? 'active',
        createdAt: _millis(r['created_at'] as String),
        updatedAt: _millis(r['updated_at'] as String),
        resumedAt: r['resumed_at'] == null ? null : _millis(r['resumed_at'] as String),
      );

  @override
  Future<void> upsert(RemoteSnapshot s) =>
      _client.from(_table).upsert(_toRow(s));

  @override
  Future<void> deleteById(String id) =>
      _client.from(_table).delete().eq('id', id);

  @override
  Future<List<RemoteSnapshot>> fetchUpdatedSince(int sinceMillis, String userId) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .gt('updated_at', _iso(sinceMillis));
    return (rows as List).map((r) => _fromRow(r as Map<String, dynamic>)).toList();
  }
}
