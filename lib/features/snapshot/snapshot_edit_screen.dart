import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/local/converters.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../services/analytics.dart';
import 'widgets/snapshot_form.dart';

class SnapshotEditScreen extends ConsumerWidget {
  const SnapshotEditScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final snap = ref.watch(snapshotByIdProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text(t.editTitle)),
      body: snap.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(t.resumeNotFound)),
        data: (s) {
          if (s == null) return Center(child: Text(t.resumeNotFound));
          return SnapshotForm(
            saveLabel: t.createSaveEdit,
            initial: SnapshotDraft(
              task: s.task,
              progress: s.progress,
              nextStep: s.nextStep,
              tags: decodeTags(s.tags),
              links: decodeLinks(s.links),
              projectId: s.projectId,
            ),
            onSave: (d) async {
              final router = GoRouter.of(context);
              await ref
                  .read(snapshotRepositoryProvider)
                  .update(
                    id: id,
                    task: d.task,
                    progress: d.progress,
                    nextStep: d.nextStep,
                    links: d.links,
                  );
              ref.read(analyticsProvider).track(AnalyticsEvent.snapshotEdited, {
                'link_count': d.links.length,
              });
              router.pop();
            },
          );
        },
      ),
    );
  }
}
