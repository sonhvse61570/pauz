import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/local/converters.dart';
import '../../../l10n/app_localizations.dart';

class SnapshotDraft {
  const SnapshotDraft({
    required this.task,
    this.progress,
    this.nextStep,
    this.tags = const [],
    this.links = const [],
    this.projectId,
  });
  final String task;
  final String? progress;
  final String? nextStep;
  final List<String> tags;
  final List<SnapshotLink> links;
  final String? projectId;
}

class SnapshotForm extends ConsumerStatefulWidget {
  const SnapshotForm({super.key, required this.onSave});
  final void Function(SnapshotDraft) onSave;

  @override
  ConsumerState<SnapshotForm> createState() => _SnapshotFormState();
}

class _SnapshotFormState extends ConsumerState<SnapshotForm> {
  final _task = TextEditingController();
  final _progress = TextEditingController();
  final _next = TextEditingController();

  @override
  void initState() {
    super.initState();
    _task.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _task.dispose();
    _progress.dispose();
    _next.dispose();
    super.dispose();
  }

  bool get _canSave => _task.text.trim().isNotEmpty;

  void _save() {
    widget.onSave(
      SnapshotDraft(
        task: _task.text.trim(),
        progress: _progress.text.trim().isEmpty ? null : _progress.text.trim(),
        nextStep: _next.text.trim().isEmpty ? null : _next.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        _Label(t.createTask),
        TextField(
          key: const Key('field_task'),
          controller: _task,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        _Label(t.createProgress),
        TextField(
          key: const Key('field_progress'),
          controller: _progress,
          maxLines: 2,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        _Label(t.createNextStep),
        TextField(
          key: const Key('field_next'),
          controller: _next,
          maxLines: 2,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('save_snapshot'),
          onPressed: _canSave ? _save : null,
          child: Text(t.createSave),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
    ),
  );
}
