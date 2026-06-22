// lib/services/export_service.dart
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/local/database.dart';

/// Exports all locally-stored snapshots and projects to a JSON file and opens
/// the native share sheet. Reads Drift (the offline-safe source of truth).
class ExportService {
  ExportService(this._db);

  final AppDatabase _db;

  Future<Map<String, Object?>> buildExport({required DateTime now}) async {
    final snapshots = await _db.getAllSnapshots();
    final projects = await _db.getAllProjects();
    return {
      'app': 'pauz',
      'exportedAt': now.toUtc().toIso8601String(),
      'snapshots': snapshots.map(_snapshotJson).toList(),
      'projects': projects.map(_projectJson).toList(),
    };
  }

  Future<void> exportToShareSheet({DateTime? now}) async {
    final stamp = (now ?? DateTime.now());
    final data = await buildExport(now: stamp);
    final dir = await getTemporaryDirectory();
    final date = stamp.toIso8601String().substring(0, 10);
    final file = File(p.join(dir.path, 'pauz-export-$date.json'));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    await Share.shareXFiles([XFile(file.path)], subject: 'Pauz data export');
  }

  Map<String, Object?> _snapshotJson(Snapshot s) => {
    'id': s.id,
    'projectId': s.projectId,
    'task': s.task,
    'progress': s.progress,
    'nextStep': s.nextStep,
    'tags': s.tags,
    'links': s.links,
    'status': s.status,
    'createdAt': _iso(s.createdAt),
    'updatedAt': _iso(s.updatedAt),
    'resumedAt': s.resumedAt == null ? null : _iso(s.resumedAt!),
  };

  Map<String, Object?> _projectJson(Project pr) => {
    'id': pr.id,
    'name': pr.name,
    'color': pr.color,
    'createdAt': _iso(pr.createdAt),
    'updatedAt': _iso(pr.updatedAt),
  };

  String _iso(int epochMillis) => DateTime.fromMillisecondsSinceEpoch(
    epochMillis,
    isUtc: true,
  ).toIso8601String();
}
