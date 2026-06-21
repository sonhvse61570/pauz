import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/local/converters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/providers.dart';
import 'tag_picker.dart';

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

const _tagOptions = ['iOS', 'Android', 'Backend', 'Design', 'P1'];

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
  final _selected = <String>{};
  final _linkRows =
      <({TextEditingController label, TextEditingController url})>[];
  String? _projectId;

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
    for (final r in _linkRows) {
      r.label.dispose();
      r.url.dispose();
    }
    super.dispose();
  }

  bool get _canSave => _task.text.trim().isNotEmpty;

  void _addLinkRow() => setState(
    () => _linkRows.add((
      label: TextEditingController(),
      url: TextEditingController(),
    )),
  );

  void _removeLinkRow(int i) => setState(() {
    _linkRows[i].label.dispose();
    _linkRows[i].url.dispose();
    _linkRows.removeAt(i);
  });

  void _save() {
    final links = [
      for (final r in _linkRows)
        if (r.url.text.trim().isNotEmpty)
          SnapshotLink(
            label: r.label.text.trim().isEmpty
                ? r.url.text.trim()
                : r.label.text.trim(),
            url: r.url.text.trim(),
          ),
    ];
    widget.onSave(
      SnapshotDraft(
        task: _task.text.trim(),
        progress: _progress.text.trim().isEmpty ? null : _progress.text.trim(),
        nextStep: _next.text.trim().isEmpty ? null : _next.text.trim(),
        tags: _selected.toList(),
        links: links,
        projectId: _projectId,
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
        const SizedBox(height: 16),
        _Label(t.snapshotProject),
        ref
            .watch(projectsProvider)
            .maybeWhen(
              data: (list) => DropdownButton<String?>(
                key: const Key('project_dropdown'),
                isExpanded: true,
                value: _projectId,
                hint: Text(t.projectNone),
                items: [
                  DropdownMenuItem(value: null, child: Text(t.projectNone)),
                  for (final p in list)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: (v) => setState(() => _projectId = v),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
        const SizedBox(height: 16),
        _Label(t.createLinks),
        for (var i = 0; i < _linkRows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: Key('link_label_$i'),
                    controller: _linkRows[i].label,
                    decoration: InputDecoration(
                      isDense: true,
                      border: const OutlineInputBorder(),
                      hintText: t.linkLabelHint,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: Key('link_url_$i'),
                    controller: _linkRows[i].url,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      isDense: true,
                      border: const OutlineInputBorder(),
                      hintText: t.linkUrlHint,
                    ),
                  ),
                ),
                IconButton(
                  key: Key('remove_link_$i'),
                  icon: const Icon(Icons.close),
                  onPressed: () => _removeLinkRow(i),
                ),
              ],
            ),
          ),
        TextButton.icon(
          key: const Key('add_link'),
          onPressed: _addLinkRow,
          icon: const Icon(Icons.add),
          label: Text(t.createAddLink),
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
