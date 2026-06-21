import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../services/analytics.dart';
import 'widgets/snapshot_form.dart';

class SnapshotCreateScreen extends ConsumerStatefulWidget {
  const SnapshotCreateScreen({super.key});
  @override
  ConsumerState<SnapshotCreateScreen> createState() => _State();
}

class _State extends ConsumerState<SnapshotCreateScreen> {
  int _remaining = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining == 0) return;
      setState(() => _remaining--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _save(SnapshotDraft d) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final t = AppLocalizations.of(context);
    try {
      final id = await ref
          .read(snapshotRepositoryProvider)
          .create(
            task: d.task,
            progress: d.progress,
            nextStep: d.nextStep,
            tags: d.tags,
            links: d.links,
            projectId: d.projectId,
          );
      ref.read(analyticsProvider).track(AnalyticsEvent.snapshotCreated, {
        'has_tag': d.tags.isNotEmpty,
        'has_project': d.projectId != null,
        'link_count': d.links.length,
      });
      await ref.read(reminderServiceProvider).onSnapshotCreated();
      router.go('/snapshot/confirm?id=$id');
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.createSaveError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: Text(t.createCancel),
        ),
        leadingWidth: 88,
        title: Text(t.createTitle),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Chip(
              avatar: const Icon(
                Icons.timer_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              label: Text('0:${_remaining.toString().padLeft(2, '0')}'),
            ),
          ),
        ],
      ),
      body: SnapshotForm(onSave: _save),
    );
  }
}
