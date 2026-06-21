import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final projects = ref.watch(projectsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.projectsTitle)),
      floatingActionButton: FloatingActionButton(
        key: const Key('projects_add'),
        onPressed: () => _edit(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: projects.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const SizedBox.shrink(),
        data: (list) => ListView(
          children: [
            for (final p in list)
              ListTile(
                key: Key('project_${p.id}'),
                leading: CircleAvatar(
                  backgroundColor: _parseColor(p.color),
                  radius: 10,
                ),
                title: Text(p.name),
                trailing: IconButton(
                  key: Key('project_delete_${p.id}'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, ref, p),
                ),
                onTap: () => _edit(context, ref, p),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Project? existing,
  ) async {
    final controller = TextEditingController(text: existing?.name ?? '');
    final t = AppLocalizations.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? t.projectsNew : t.projectName),
        content: TextField(
          key: const Key('project_name_field'),
          controller: controller,
          decoration: InputDecoration(hintText: t.projectName),
        ),
        actions: [
          TextButton(
            key: const Key('project_save'),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(t.createSave),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    final repo = ref.read(projectRepositoryProvider);
    if (existing == null) {
      await repo.create(name: name);
    } else {
      await repo.rename(existing.id, name);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Project p,
  ) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(t.projectDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.projectNone),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.projectDelete),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(projectRepositoryProvider).delete(p.id);
  }
}

Color _parseColor(String hex) {
  final v = hex.replaceFirst('#', '');
  return Color(int.parse('FF$v', radix: 16));
}
