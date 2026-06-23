import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/text_styles.dart';
import '../../../data/local/converters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/providers.dart';
import '../../../shared/widgets/primary_cta.dart';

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
  const SnapshotForm({
    super.key,
    required this.onSave,
    this.initial,
    this.saveLabel,
  });
  final void Function(SnapshotDraft) onSave;
  final SnapshotDraft? initial;
  final String? saveLabel;

  @override
  ConsumerState<SnapshotForm> createState() => _SnapshotFormState();
}

class _LinkRow {
  _LinkRow({String label = '', String url = ''})
    : label = TextEditingController(text: label),
      url = TextEditingController(text: url);
  final TextEditingController label;
  final TextEditingController url;
  void dispose() {
    label.dispose();
    url.dispose();
  }
}

class _SnapshotFormState extends ConsumerState<SnapshotForm> {
  late final TextEditingController _task;
  late final TextEditingController _progress;
  late final TextEditingController _next;
  late final List<_LinkRow> _links;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _task = TextEditingController(text: i?.task ?? '');
    _progress = TextEditingController(text: i?.progress ?? '');
    _next = TextEditingController(text: i?.nextStep ?? '');
    _links = [
      for (final l in i?.links ?? const <SnapshotLink>[])
        _LinkRow(label: l.label, url: l.url),
    ];
    _task.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _task.dispose();
    _progress.dispose();
    _next.dispose();
    for (final r in _links) {
      r.dispose();
    }
    super.dispose();
  }

  bool get _canSave => _task.text.trim().isNotEmpty;

  List<SnapshotLink> _cleanLinks() {
    final out = <SnapshotLink>[];
    for (final r in _links) {
      final url = r.url.text.trim();
      if (url.isEmpty) continue;
      final label = r.label.text.trim();
      out.add(SnapshotLink(label: label.isEmpty ? url : label, url: url));
    }
    return out;
  }

  Future<void> _maybeFetchTitle(_LinkRow row) async {
    final url = row.url.text.trim();
    if (url.isEmpty || row.label.text.trim().isNotEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final title = await ref.read(linkPreviewServiceProvider).fetchTitle(uri);
    if (!mounted || title == null) return;
    if (row.label.text.trim().isEmpty) row.label.text = title;
  }

  void _save() {
    widget.onSave(
      SnapshotDraft(
        task: _task.text.trim(),
        progress: _progress.text.trim().isEmpty ? null : _progress.text.trim(),
        nextStep: _next.text.trim().isEmpty ? null : _next.text.trim(),
        tags: widget.initial?.tags ?? const [],
        projectId: widget.initial?.projectId,
        links: _cleanLinks(),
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
        _Label(t.createLinks),
        for (var idx = 0; idx < _links.length; idx++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      TextField(
                        key: Key('link_url_$idx'),
                        controller: _links[idx].url,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          hintText: t.linkUrlHint,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                        onEditingComplete: () => _maybeFetchTitle(_links[idx]),
                        onTapOutside: (_) => _maybeFetchTitle(_links[idx]),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: Key('link_label_$idx'),
                        controller: _links[idx].label,
                        decoration: InputDecoration(
                          hintText: t.linkLabelHint,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: Key('remove_link_$idx'),
                  icon: const Icon(Icons.close),
                  onPressed: () =>
                      setState(() => _links.removeAt(idx).dispose()),
                ),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('add_link'),
            onPressed: () => setState(() => _links.add(_LinkRow())),
            icon: const Icon(Icons.add),
            label: Text(t.createAddLink),
          ),
        ),
        const SizedBox(height: 16),
        PrimaryCta(
          key: const Key('save_snapshot'),
          label: widget.saveLabel ?? t.createSave,
          onPressed: _canSave ? _save : null,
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
    child: Text(text, style: AppText.fieldLabel),
  );
}
