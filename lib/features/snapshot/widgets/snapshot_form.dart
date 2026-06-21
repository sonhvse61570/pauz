import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import 'tag_picker.dart';

class SnapshotDraft {
  const SnapshotDraft({
    required this.task,
    this.progress,
    this.nextStep,
    this.tags = const [],
  });
  final String task;
  final String? progress;
  final String? nextStep;
  final List<String> tags;
}

const _tagOptions = ['iOS', 'Android', 'Backend', 'Design', 'P1'];

class SnapshotForm extends StatefulWidget {
  const SnapshotForm({super.key, required this.onSave});
  final void Function(SnapshotDraft) onSave;

  @override
  State<SnapshotForm> createState() => _SnapshotFormState();
}

class _SnapshotFormState extends State<SnapshotForm> {
  final _task = TextEditingController();
  final _progress = TextEditingController();
  final _next = TextEditingController();
  final _selected = <String>{};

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
        tags: _selected.toList(),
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
        const SizedBox(height: 16),
        TagPicker(
          options: _tagOptions,
          selected: _selected,
          onToggle: (tag) => setState(
            () => _selected.contains(tag)
                ? _selected.remove(tag)
                : _selected.add(tag),
          ),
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
