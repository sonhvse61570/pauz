# Phase 7A Quick Wins Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship four local retention features — Timeline search, snapshot editing, link-title preview, and a Resume action on the interrupt reminder — as v1.7.0.

**Architecture:** All client-side; no schema migration, no backend, no new credentials. Pure-function cores (search filter, HTML title parse) are unit-tested; services hide platform/network behind injectable interfaces with fakes (mirrors existing `launchUrlProvider` / `ReminderNotifier` patterns). Edits flow through the existing Drift→`sync_queue`→`SyncEngine` last-write-wins path.

**Tech Stack:** Flutter, Riverpod, Drift, go_router, flutter_local_notifications 18, `http` (new), gen-l10n (intl ARB).

## Global Constraints

- No `Co-Authored-By` trailer in commits.
- All artifacts (code, comments, commit messages, ARB values) in English.
- `dart format .`, `flutter analyze` (zero issues), and `flutter test` must pass before every commit.
- ARB keys must be added to **all** locale files (`app_en.arb`, `app_vi.arb`, `app_zh.arb`, `app_ja.arb`, `app_es.arb`, `app_he.arb`, `app_ko.arb`); non-English may copy English text as a placeholder translation. Run `flutter gen-l10n` (or a build) after ARB edits so `AppLocalizations` regenerates.
- Branch: `feature/phase-7a-quick-wins` (already created off `develop`, already holds the widget-fix + spec commits).

---

### Task 1: Link preview service

**Files:**
- Modify: `pubspec.yaml` (add `http`)
- Create: `lib/services/link_preview_service.dart`
- Modify: `lib/providers/providers.dart` (add `linkPreviewServiceProvider`)
- Test: `test/services/link_preview_service_test.dart`

**Interfaces:**
- Produces: `String? parseHtmlTitle(String html)`; `abstract class LinkPreviewService { Future<String?> fetchTitle(Uri uri); }`; `class FakeLinkPreviewService implements LinkPreviewService`; `final linkPreviewServiceProvider = Provider<LinkPreviewService>(...)`.

- [ ] **Step 1: Write the failing test**

```dart
// test/services/link_preview_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/services/link_preview_service.dart';

void main() {
  group('parseHtmlTitle', () {
    test('extracts and trims the <title>', () {
      expect(
        parseHtmlTitle('<html><head><title>  Hello PR #42  </title></head></html>'),
        'Hello PR #42',
      );
    });
    test('is case-insensitive and handles attributes/newlines', () {
      expect(parseHtmlTitle('<TITLE\n>Ticket</TITLE>'), 'Ticket');
    });
    test('returns null when no title', () {
      expect(parseHtmlTitle('<html><head></head></html>'), isNull);
    });
    test('returns null for empty title', () {
      expect(parseHtmlTitle('<title>   </title>'), isNull);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/link_preview_service_test.dart`
Expected: FAIL — `link_preview_service.dart` / `parseHtmlTitle` not found.

- [ ] **Step 3: Add the `http` dependency**

In `pubspec.yaml`, under `dependencies:` (alongside `dio`/`supabase_flutter`), add:

```yaml
  http: ^1.2.0
```

Run: `flutter pub get`

- [ ] **Step 4: Write the implementation**

```dart
// lib/services/link_preview_service.dart
import 'dart:async';

import 'package:http/http.dart' as http;

/// Extracts the trimmed contents of the first `<title>` tag, or null.
String? parseHtmlTitle(String html) {
  final match = RegExp(
    r'<title[^>]*>(.*?)</title>',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(html);
  if (match == null) return null;
  final title = match.group(1)?.trim() ?? '';
  return title.isEmpty ? null : title;
}

/// Fetches a human-readable title for a pasted reference URL.
abstract class LinkPreviewService {
  Future<String?> fetchTitle(Uri uri);
}

/// Real implementation: a short-timeout GET, parsing the HTML `<title>`.
/// Only http/https are fetched; anything else (or any failure) returns null.
class HttpLinkPreviewService implements LinkPreviewService {
  HttpLinkPreviewService({http.Client? client, this.timeout = const Duration(seconds: 5)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  @override
  Future<String?> fetchTitle(Uri uri) async {
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    try {
      final res = await _client.get(uri).timeout(timeout);
      if (res.statusCode != 200) return null;
      return parseHtmlTitle(res.body);
    } catch (_) {
      return null;
    }
  }
}

/// Test double — returns a preset title regardless of the URL.
class FakeLinkPreviewService implements LinkPreviewService {
  FakeLinkPreviewService(this.title);
  final String? title;
  @override
  Future<String?> fetchTitle(Uri uri) async => title;
}
```

- [ ] **Step 5: Register the provider**

In `lib/providers/providers.dart`, add an import `import '../services/link_preview_service.dart';` and a provider near the other service providers:

```dart
final linkPreviewServiceProvider = Provider<LinkPreviewService>(
  (ref) => HttpLinkPreviewService(),
);
```

- [ ] **Step 6: Run tests + format/analyze**

Run: `flutter test test/services/link_preview_service_test.dart && dart format . && flutter analyze`
Expected: tests PASS, no analyze issues.

- [ ] **Step 7: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/services/link_preview_service.dart lib/providers/providers.dart test/services/link_preview_service_test.dart
git commit -m "feat(links): add LinkPreviewService with HTML title parsing"
```

---

### Task 2: Timeline search

**Files:**
- Create: `lib/features/timeline/snapshot_search.dart`
- Modify: `lib/providers/providers.dart` (add `searchQueryProvider`)
- Modify: `lib/features/timeline/timeline_screen.dart`
- Modify: ARB files (add `searchHint`)
- Test: `test/features/timeline/snapshot_search_test.dart`

**Interfaces:**
- Consumes: existing `allSnapshotsProvider`, `tagFilterProvider`, `filterByTag`.
- Produces: `List<Snapshot> searchSnapshots(List<Snapshot> items, String query)`; `searchQueryProvider` (`NotifierProvider<SearchQueryNotifier, String>` with `void set(String)`).

- [ ] **Step 1: Write the failing test**

```dart
// test/features/timeline/snapshot_search_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/snapshot_search.dart';

Snapshot _s({required String id, required String task, String? progress, String? nextStep}) =>
    Snapshot(
      id: id, userId: 'u', task: task, progress: progress, nextStep: nextStep,
      tags: '[]', links: '[]', projectId: null, status: 'active',
      createdAt: 0, updatedAt: 0, resumedAt: null,
    );

void main() {
  final items = [
    _s(id: '1', task: 'Refactor SyncEngine'),
    _s(id: '2', task: 'Write docs', progress: 'drafting the API guide'),
    _s(id: '3', task: 'Fix bug', nextStep: 'add a regression test'),
  ];

  test('empty query returns all', () {
    expect(searchSnapshots(items, '').length, 3);
    expect(searchSnapshots(items, '   ').length, 3);
  });
  test('matches task case-insensitively', () {
    expect(searchSnapshots(items, 'sync').map((s) => s.id), ['1']);
  });
  test('matches progress and nextStep', () {
    expect(searchSnapshots(items, 'API').map((s) => s.id), ['2']);
    expect(searchSnapshots(items, 'regression').map((s) => s.id), ['3']);
  });
  test('no match returns empty', () {
    expect(searchSnapshots(items, 'zzz'), isEmpty);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/timeline/snapshot_search_test.dart`
Expected: FAIL — `snapshot_search.dart` not found.

- [ ] **Step 3: Write the implementation**

```dart
// lib/features/timeline/snapshot_search.dart
import '../../data/local/database.dart';

/// Filters snapshots whose task / progress / next step contain [query]
/// (case-insensitive). A blank query returns the list unchanged.
List<Snapshot> searchSnapshots(List<Snapshot> items, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return items;
  return items.where((s) {
    final haystack = [
      s.task,
      s.progress ?? '',
      s.nextStep ?? '',
    ].join('\n').toLowerCase();
    return haystack.contains(q);
  }).toList();
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/features/timeline/snapshot_search_test.dart`
Expected: PASS.

- [ ] **Step 5: Add the search-query provider**

In `lib/providers/providers.dart` add an import `import '../features/timeline/snapshot_search.dart';` (used by the screen) and, near `StatsPeriodNotifier`:

```dart
class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String value) => state = value;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);
```

- [ ] **Step 6: Add ARB key**

Add to every locale ARB (English value shown; others may reuse it):

```json
"searchHint": "Search snapshots",
"@searchHint": {}
```

Run: `flutter gen-l10n`

- [ ] **Step 7: Wire search into the Timeline**

In `lib/features/timeline/timeline_screen.dart`:
- add imports for `snapshot_search.dart` is via provider; read the query: inside `build`, add `final query = ref.watch(searchQueryProvider);`.
- in the `data:` builder, after computing `filtered`, change it to compose search then tag:

```dart
final searched = searchSnapshots(list, query);
final tags = {for (final s in list) ...decodeTags(s.tags)}.toList()..sort();
final filtered = filterByTag(searched, tag);
```

- insert a search field as the first child of the outer `Column` (above the tag-chip `SizedBox`):

```dart
Padding(
  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
  child: TextField(
    key: const Key('timeline_search'),
    onChanged: (v) => ref.read(searchQueryProvider.notifier).set(v),
    decoration: InputDecoration(
      isDense: true,
      prefixIcon: const Icon(Icons.search, size: 20),
      hintText: t.searchHint,
      border: const OutlineInputBorder(),
    ),
  ),
),
```

(Add `import '../../features/timeline/snapshot_search.dart';` — adjust relative path to `snapshot_search.dart` in the same dir: `import 'snapshot_search.dart';`.)

- [ ] **Step 8: Run format/analyze/tests**

Run: `dart format . && flutter analyze && flutter test`
Expected: clean, all pass.

- [ ] **Step 9: Commit**

```bash
git add lib/features/timeline/ lib/providers/providers.dart lib/l10n/ test/features/timeline/snapshot_search_test.dart
git commit -m "feat(timeline): add text search composed with tag filter"
```

---

### Task 3: Repository `update` + analytics event

**Files:**
- Modify: `lib/services/analytics.dart` (add `snapshotEdited`)
- Modify: `lib/data/repositories/snapshot_repository.dart`
- Test: `test/data/snapshot_repository_update_test.dart`

**Interfaces:**
- Consumes: `AppDatabase.getSnapshotById`, `updateSnapshotRow`, `enqueue` (existing, used by `markResumed`); `SnapshotLink`, `encodeLinks`.
- Produces: `Future<void> SnapshotRepository.update({required String id, required String task, String? progress, String? nextStep, List<SnapshotLink> links})`; `AnalyticsEvent.snapshotEdited = 'snapshot_edited'`.

- [ ] **Step 1: Write the failing test**

```dart
// test/data/snapshot_repository_update_test.dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/converters.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/data/repositories/snapshot_repository.dart';

void main() {
  late AppDatabase db;
  late SnapshotRepository repo;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SnapshotRepository(db, resolveUserId: () async => 'u', now: () => 1000);
  });
  tearDown(() => db.close());

  test('update changes fields, bumps updatedAt, enqueues an update op', () async {
    final id = await repo.create(task: 'old');
    final repo2 = SnapshotRepository(db, resolveUserId: () async => 'u', now: () => 2000);
    await repo2.update(
      id: id, task: 'new', progress: 'p', nextStep: 'n',
      links: const [SnapshotLink(label: 'PR', url: 'https://x')],
    );
    final row = await db.getSnapshotById(id);
    expect(row!.task, 'new');
    expect(row.progress, 'p');
    expect(row.nextStep, 'n');
    expect(row.updatedAt, 2000);
    expect(decodeLinks(row.links).single.url, 'https://x');

    final ops = await db.select(db.syncQueue).get();
    expect(ops.where((o) => o.operation == 'update' && o.rowId == id), isNotEmpty);
  });

  test('update on a missing row is a no-op', () async {
    await repo.update(id: 'nope', task: 'x', progress: null, nextStep: null, links: const []);
    expect(await db.getSnapshotById('nope'), isNull);
  });
}
```

> If `AppDatabase.forTesting` is not the constructor used elsewhere, copy the in-memory DB setup from an existing repository/sync test in `test/` verbatim.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/data/snapshot_repository_update_test.dart`
Expected: FAIL — `update` not defined.

- [ ] **Step 3: Add the analytics event**

In `lib/services/analytics.dart`, beside `snapshotCreated`:

```dart
  static const String snapshotEdited = 'snapshot_edited';
```

- [ ] **Step 4: Implement `update`**

In `lib/data/repositories/snapshot_repository.dart`, after `markResumed`:

```dart
  Future<void> update({
    required String id,
    required String task,
    String? progress,
    String? nextStep,
    List<SnapshotLink> links = const [],
  }) async {
    final existing = await _db.getSnapshotById(id);
    if (existing == null) return;
    final ts = _now();
    await _db.updateSnapshotRow(
      existing
          .copyWith(
            task: task,
            progress: Value(progress),
            nextStep: Value(nextStep),
            links: encodeLinks(links),
            updatedAt: ts,
          )
          .toCompanion(true),
    );
    await _db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'update',
        syncTableName: 'snapshots',
        rowId: id,
        payload: '{}',
        createdAt: ts,
      ),
    );
  }
```

> `progress`/`nextStep` are nullable Drift columns, so wrap in `Value(...)`. `links`/`task`/`updatedAt` are non-null. Confirm against the generated `copyWith` signature in `database.g.dart`; adjust `Value()` wrapping to match.

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/data/snapshot_repository_update_test.dart`
Expected: PASS.

- [ ] **Step 6: Format/analyze/commit**

```bash
dart format . && flutter analyze
git add lib/services/analytics.dart lib/data/repositories/snapshot_repository.dart test/data/snapshot_repository_update_test.dart
git commit -m "feat(snapshot): add SnapshotRepository.update + snapshot_edited event"
```

---

### Task 4: SnapshotForm — initial values + Links section + title preview

**Files:**
- Modify: `lib/features/snapshot/widgets/snapshot_form.dart`
- Modify: ARB files (link strings)
- Test: `test/features/snapshot/snapshot_form_test.dart` (extend if present, else create)

**Interfaces:**
- Consumes: `SnapshotLink`, `linkPreviewServiceProvider` (Task 1), `SnapshotDraft` (existing, already has `links`).
- Produces: `SnapshotForm({Key?, required void Function(SnapshotDraft) onSave, SnapshotDraft? initial, String? saveLabel})` that seeds fields from `initial` and emits `links` in the draft.

- [ ] **Step 1: Write the failing widget test**

```dart
// test/features/snapshot/snapshot_form_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/converters.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/link_preview_service.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';

Widget _host(Widget child, {LinkPreviewService? preview}) => ProviderScope(
      overrides: [
        if (preview != null) linkPreviewServiceProvider.overrideWithValue(preview),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('seeds fields from initial draft', (tester) async {
    SnapshotDraft? saved;
    await tester.pumpWidget(_host(SnapshotForm(
      initial: const SnapshotDraft(task: 'T', progress: 'P', nextStep: 'N'),
      onSave: (d) => saved = d,
    )));
    await tester.pumpAndSettle();
    expect(find.text('T'), findsOneWidget);
    expect(find.text('P'), findsOneWidget);
    expect(find.text('N'), findsOneWidget);
  });

  testWidgets('emits links and drops empty-url rows', (tester) async {
    SnapshotDraft? saved;
    await tester.pumpWidget(_host(SnapshotForm(
      initial: const SnapshotDraft(
        task: 'T',
        links: [SnapshotLink(label: 'PR', url: 'https://x'), SnapshotLink(label: '', url: '')],
      ),
      onSave: (d) => saved = d,
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_snapshot')));
    expect(saved!.links.length, 1);
    expect(saved!.links.single.url, 'https://x');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/snapshot/snapshot_form_test.dart`
Expected: FAIL — `SnapshotForm` has no `initial` param.

- [ ] **Step 3: Add link ARB keys**

Add to every locale ARB:

```json
"createLinks": "Links",
"@createLinks": {},
"createAddLink": "Add link",
"@createAddLink": {},
"linkLabelHint": "Label (optional)",
"@linkLabelHint": {},
"linkUrlHint": "https://…",
"@linkUrlHint": {},
"createSaveEdit": "Save changes",
"@createSaveEdit": {}
```

Run: `flutter gen-l10n`

- [ ] **Step 4: Rewrite `snapshot_form.dart`**

Add `initial` + `saveLabel`, seed controllers, add a stateful links list, and emit links. Full file:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/local/converters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/providers.dart';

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
  const SnapshotForm({super.key, required this.onSave, this.initial, this.saveLabel});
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
    _links = [for (final l in i?.links ?? const []) _LinkRow(label: l.label, url: l.url)];
    _task.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _task.dispose();
    _progress.dispose();
    _next.dispose();
    for (final r in _links) r.dispose();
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
    widget.onSave(SnapshotDraft(
      task: _task.text.trim(),
      progress: _progress.text.trim().isEmpty ? null : _progress.text.trim(),
      nextStep: _next.text.trim().isEmpty ? null : _next.text.trim(),
      tags: widget.initial?.tags ?? const [],
      projectId: widget.initial?.projectId,
      links: _cleanLinks(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        _Label(t.createTask),
        TextField(key: const Key('field_task'), controller: _task,
            decoration: const InputDecoration(border: OutlineInputBorder())),
        const SizedBox(height: 16),
        _Label(t.createProgress),
        TextField(key: const Key('field_progress'), controller: _progress, maxLines: 2,
            decoration: const InputDecoration(border: OutlineInputBorder())),
        const SizedBox(height: 16),
        _Label(t.createNextStep),
        TextField(key: const Key('field_next'), controller: _next, maxLines: 2,
            decoration: const InputDecoration(border: OutlineInputBorder())),
        const SizedBox(height: 16),
        _Label(t.createLinks),
        for (var idx = 0; idx < _links.length; idx++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(
                child: Column(children: [
                  TextField(
                    controller: _links[idx].url,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(hintText: t.linkUrlHint, isDense: true,
                        border: const OutlineInputBorder()),
                    onEditingComplete: () => _maybeFetchTitle(_links[idx]),
                    onTapOutside: (_) => _maybeFetchTitle(_links[idx]),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _links[idx].label,
                    decoration: InputDecoration(hintText: t.linkLabelHint, isDense: true,
                        border: const OutlineInputBorder()),
                  ),
                ]),
              ),
              IconButton(
                key: Key('remove_link_$idx'),
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _links.removeAt(idx).dispose()),
              ),
            ]),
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
        FilledButton(
          key: const Key('save_snapshot'),
          onPressed: _canSave ? _save : null,
          child: Text(widget.saveLabel ?? t.createSave),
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
        child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
      );
}
```

- [ ] **Step 5: Run the widget test to verify it passes**

Run: `flutter test test/features/snapshot/snapshot_form_test.dart`
Expected: PASS.

- [ ] **Step 6: Add a preview test**

Append to the test file:

```dart
  testWidgets('fetches title into an empty label via fake', (tester) async {
    SnapshotDraft? saved;
    await tester.pumpWidget(_host(
      SnapshotForm(
        initial: const SnapshotDraft(task: 'T', links: [SnapshotLink(label: '', url: 'https://x')]),
        onSave: (d) => saved = d,
      ),
      preview: FakeLinkPreviewService('Fetched Title'),
    ));
    await tester.pumpAndSettle();
    // Trigger onTapOutside by tapping the task field.
    await tester.tap(find.byKey(const Key('field_task')));
    await tester.pumpAndSettle();
    expect(find.text('Fetched Title'), findsOneWidget);
  });
```

Run: `flutter test test/features/snapshot/snapshot_form_test.dart`
Expected: PASS. (If `onTapOutside` does not fire in the test harness, switch the assertion to call the row's fetch through `onEditingComplete` via `tester.testTextInput.receiveAction(TextInputAction.done)` after entering the URL field.)

- [ ] **Step 7: Format/analyze/commit**

```bash
dart format . && flutter analyze && flutter test
git add lib/features/snapshot/widgets/snapshot_form.dart lib/l10n/ test/features/snapshot/snapshot_form_test.dart
git commit -m "feat(snapshot): form supports initial values, links input, and title preview"
```

---

### Task 5: Edit screen + route + detail entry point

**Files:**
- Create: `lib/features/snapshot/snapshot_edit_screen.dart`
- Modify: `lib/app/router.dart` (add `/snapshot/:id/edit`)
- Modify: `lib/features/snapshot/snapshot_detail_screen.dart` (edit pencil, active only)
- Modify: ARB files (`editTitle`, `detailEdit`)
- Test: `test/features/snapshot/snapshot_edit_test.dart`

**Interfaces:**
- Consumes: `snapshotByIdProvider`, `snapshotRepositoryProvider.update` (Task 3), `SnapshotForm(initial:, saveLabel:)` (Task 4), `decodeLinks`, `analyticsProvider`, `AnalyticsEvent.snapshotEdited`.

- [ ] **Step 1: Add ARB keys**

```json
"editTitle": "Edit snapshot",
"@editTitle": {},
"detailEdit": "Edit",
"@detailEdit": {}
```

Run: `flutter gen-l10n`

- [ ] **Step 2: Create the edit screen**

```dart
// lib/features/snapshot/snapshot_edit_screen.dart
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
        error: (_, __) => Center(child: Text(t.resumeNotFound)),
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
              await ref.read(snapshotRepositoryProvider).update(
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
```

- [ ] **Step 3: Add the route**

In `lib/app/router.dart`, beside the `/snapshot/:id` route, add (import the screen at top):

```dart
GoRoute(
  path: '/snapshot/:id/edit',
  builder: (c, s) => SnapshotEditScreen(id: s.pathParameters['id']!),
),
```

> Register `/snapshot/:id/edit` **before** `/snapshot/:id` if go_router matches in order in this project; verify by checking how `/snapshot/create` and `/snapshot/confirm` coexist with `/snapshot/:id` (they are listed before it). Place the edit route immediately before `/snapshot/:id`.

- [ ] **Step 4: Add the edit affordance in detail**

In `lib/features/snapshot/snapshot_detail_screen.dart`, change `appBar: AppBar(),` to include an actions list that shows the pencil only for active snapshots. Since `s` is available inside the `data:` builder but the `AppBar` is built outside it, move the `AppBar` to depend on the loaded snapshot — simplest: keep `AppBar()` and instead render the edit button as part of the body header, OR rebuild the Scaffold inside `data:`. Use this minimal approach — add to the `Column` children (after the title `Text`), a trailing edit button row only when active:

```dart
// inside data: builder, replace the title Text(...) with:
Row(
  children: [
    Expanded(
      child: Text(
        s.task,
        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2),
      ),
    ),
    if (s.status == 'active')
      IconButton(
        key: const Key('edit_snapshot'),
        icon: const Icon(Icons.edit_outlined),
        tooltip: t.detailEdit,
        onPressed: () => context.push('/snapshot/$id/edit'),
      ),
  ],
),
```

- [ ] **Step 5: Write the widget test**

```dart
// test/features/snapshot/snapshot_edit_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/features/snapshot/snapshot_detail_screen.dart';

// Build a ProviderScope overriding snapshotByIdProvider with an active snapshot,
// pump SnapshotDetailScreen, and assert the edit button shows; repeat with a
// 'resumed' snapshot and assert it is absent.
// (Use the existing detail-screen test in test/ as the template for overrides.)
```

Implement the two cases using the existing detail-screen test's override style (override `snapshotByIdProvider(id)`); assert `find.byKey(const Key('edit_snapshot'))` is present for `status:'active'` and absent for `status:'resumed'`.

- [ ] **Step 6: Run + commit**

```bash
dart format . && flutter analyze && flutter test
git add lib/features/snapshot/ lib/app/router.dart lib/l10n/ test/features/snapshot/snapshot_edit_test.dart
git commit -m "feat(snapshot): edit screen, route, and detail edit affordance (active only)"
```

---

### Task 6: Resume action on the interrupt reminder

**Files:**
- Modify: `lib/services/reminder_notifier.dart` (add `NotificationAction`, extend `schedule`, `onTap` signature)
- Modify: `lib/services/fln_reminder_notifier.dart` (map actions, Darwin category, forward actionId)
- Modify: `lib/services/reminder_service.dart` (`onAppPaused` takes `activeSnapshotId`, builds Resume action)
- Modify: `lib/providers/providers.dart` (pass active id; route resume action)
- Modify: existing reminder tests; ARB (`reminderResume`, `reminderCapture`)
- Test: extend `test/services/reminder_service_test.dart` (or the existing reminder test file)

**Interfaces:**
- Consumes: `currentActiveSnapshot` (`lib/features/widget/current_context.dart`), `allSnapshotsProvider`.
- Produces: `class NotificationAction { final String id; final String title; }`; `ReminderNotifier.schedule(..., {List<NotificationAction> actions = const []})`; `ReminderNotifier.onTap` becomes `void Function(String actionId, String payload)?`; `ReminderService.onAppPaused({..., String? activeSnapshotId})`.

- [ ] **Step 1: Write/adjust the failing test**

```dart
// test/services/reminder_service_resume_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/reminder_notifier.dart';
import 'package:pauz/services/reminder_service.dart';

class _SpyNotifier implements ReminderNotifier {
  List<NotificationAction> lastActions = const [];
  String? lastPayload;
  bool granted = true;
  @override
  Future<void> schedule({required int id, required String title, required String body,
      required Duration delay, required String payload, List<NotificationAction> actions = const []}) async {
    lastActions = actions;
    lastPayload = payload;
  }
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<bool> hasPermission() async => granted;
  @override
  Future<bool> requestPermission() async => granted;
}

void main() {
  // Use the same in-memory Hive box setup as the existing reminder_service_test.dart.
  test('schedules a Resume action targeting the active snapshot', () async {
    // ... set up box with reminders_enabled=true ...
    // final spy = _SpyNotifier();
    // final svc = ReminderService(notifier: spy, box: box, now: () => DateTime(2026));
    // await svc.onAppPaused(activeForeground: const Duration(minutes: 5),
    //     title: 'x', body: 'y', activeSnapshotId: 'abc');
    // expect(spy.lastActions.any((a) => a.id == 'resume'), isTrue);
    // expect(spy.lastPayload, '/snapshot/abc');  // body-tap also resumes when active
  });
}
```

> Fill the `box` setup by copying it verbatim from the existing `test/services/reminder_service_test.dart`. Keep the existing reminder tests passing by adding the new `activeSnapshotId` named param with a default of `null`.

- [ ] **Step 2: Run to verify it fails**

Run: `flutter test test/services/`
Expected: FAIL — `NotificationAction` / `activeSnapshotId` not defined; existing tests still compile only after Step 3.

- [ ] **Step 3: Extend the notifier interface**

In `lib/services/reminder_notifier.dart`:

```dart
class NotificationAction {
  const NotificationAction({required this.id, required this.title});
  final String id;
  final String title;
}

abstract class ReminderNotifier {
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required Duration delay,
    required String payload,
    List<NotificationAction> actions = const [],
  });
  Future<void> cancel(int id);
  Future<bool> requestPermission();
  Future<bool> hasPermission();
}
```

(If `onTap` is declared on the interface, change it to `void Function(String actionId, String payload)?`; otherwise it lives only on `FlnReminderNotifier`.)

- [ ] **Step 4: Update `ReminderService`**

In `lib/services/reminder_service.dart`, change `onAppPaused` to accept `String? activeSnapshotId` and build the Resume action + payload:

```dart
  Future<bool> onAppPaused({
    required Duration activeForeground,
    required String title,
    required String body,
    String? activeSnapshotId,
    String resumeActionTitle = 'Resume',
    String captureActionTitle = 'Capture',
  }) async {
    final allowed = _policy.shouldSchedule(
      activeForeground: activeForeground,
      enabled: isEnabled,
      permissionGranted: await _notifier.hasPermission(),
      todayCount: _todayCount(),
    );
    if (!allowed) return false;
    final hasActive = activeSnapshotId != null && activeSnapshotId.isNotEmpty;
    await _notifier.schedule(
      id: _reminderId,
      title: title,
      body: body,
      delay: _delay,
      payload: hasActive ? '/snapshot/$activeSnapshotId' : '/snapshot/create',
      actions: [
        if (hasActive) NotificationAction(id: 'resume', title: resumeActionTitle),
        NotificationAction(id: 'capture', title: captureActionTitle),
      ],
    );
    await _bumpCount();
    return true;
  }
```

- [ ] **Step 5: Map actions in `FlnReminderNotifier`**

In `lib/services/fln_reminder_notifier.dart`:
- change `onTap` to `void Function(String actionId, String payload)?`.
- register a Darwin category with the actions at `init` (category id `'reminders'`); pass `categoryIdentifier: 'reminders'` in `DarwinNotificationDetails`.
- in `onDidReceiveNotificationResponse` and the cold-start path, call `onTap?.call(response.actionId ?? '', payload)`.
- in `schedule`, map `actions` to `AndroidNotificationAction(a.id, a.title)` (list on `AndroidNotificationDetails`) and use the registered iOS category.

Concrete `schedule` body:

```dart
  @override
  Future<void> schedule({
    required int id, required String title, required String body,
    required Duration delay, required String payload,
    List<NotificationAction> actions = const [],
  }) {
    final when = tz.TZDateTime.now(tz.local).add(delay);
    return _plugin.zonedSchedule(
      id, title, body, when,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId, _channelName,
          importance: Importance.high, priority: Priority.high,
          actions: [for (final a in actions) AndroidNotificationAction(a.id, a.title)],
        ),
        iOS: const DarwinNotificationDetails(categoryIdentifier: 'reminders'),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }
```

For the iOS category, in `init`'s `DarwinInitializationSettings`, add:

```dart
notificationCategories: [
  DarwinNotificationCategory('reminders', actions: [
    DarwinNotificationAction.plain('resume', 'Resume'),
    DarwinNotificationAction.plain('capture', 'Capture'),
  ]),
],
```

- [ ] **Step 6: Wire provider routing + active id**

In `lib/providers/providers.dart` `reminderControllerProvider`:
- change `notifier.onTap = (payload) {...}` to `notifier.onTap = (actionId, payload) {...}` — route to `payload` (both the body tap and the `resume`/`capture` actions already carry the correct path in `payload`; `capture` action overrides to `/snapshot/create`):

```dart
notifier.onTap = (actionId, payload) {
  ref.read(analyticsProvider).track(AnalyticsEvent.reminderTapped);
  final target = actionId == 'capture' ? '/snapshot/create' : payload;
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => ref.read(routerProvider).go(target),
  );
};
```

- in `_ReminderLifecycleObserver.onPaused`, compute the active id and pass it:

```dart
onPaused: (activeForeground) async {
  final l = await AppLocalizations.delegate.load(ref.read(localeProvider));
  final list = ref.read(allSnapshotsProvider).value ?? const <Snapshot>[];
  final active = currentActiveSnapshot(list);
  final scheduled = await service.onAppPaused(
    activeForeground: activeForeground,
    title: l.reminderTitle,
    body: l.reminderBody,
    activeSnapshotId: active?.id,
    resumeActionTitle: l.reminderResume,
    captureActionTitle: l.reminderCapture,
  );
  if (scheduled) ref.read(analyticsProvider).track(AnalyticsEvent.reminderReceived);
},
```

Add imports for `currentActiveSnapshot` (`../features/widget/current_context.dart`) and ensure `Snapshot` is imported.

- [ ] **Step 7: Add ARB keys**

```json
"reminderResume": "Resume",
"@reminderResume": {},
"reminderCapture": "Capture",
"@reminderCapture": {}
```

Run: `flutter gen-l10n`

- [ ] **Step 8: Fix existing reminder tests + run**

Update any existing reminder test that implements `ReminderNotifier` or sets `onTap` to the new signatures (add `actions` param with default; `onTap` takes two args). Run:

Run: `flutter test test/services/ && dart format . && flutter analyze`
Expected: all pass, clean.

- [ ] **Step 9: Commit**

```bash
git add lib/services/reminder_notifier.dart lib/services/fln_reminder_notifier.dart lib/services/reminder_service.dart lib/providers/providers.dart lib/l10n/ test/services/
git commit -m "feat(reminders): add Resume/Capture actions deep-linking the active snapshot"
```

---

### Task 7: Full verification + version bump

**Files:**
- Modify: `pubspec.yaml` (version → `1.7.0+7`)

- [ ] **Step 1: Full test + analyze + format**

Run: `dart format --set-exit-if-changed . && flutter analyze && flutter test`
Expected: no formatting changes, zero analyze issues, all tests pass.

- [ ] **Step 2: Android build sanity (Glance + new code compile)**

Run: `flutter build apk --flavor dev --debug --target lib/main_dev.dart`
Expected: `✓ Built …app-dev-debug.apk`.

- [ ] **Step 3: Bump version**

In `pubspec.yaml`, set `version: 1.7.0+7`.

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml
git commit -m "chore: bump version to 1.7.0 (phase 7a quick wins + widget fix)"
```

---

## Self-Review (completed)

- **Spec coverage:** Search → T2; Edit → T3 (repo) + T4 (form) + T5 (screen/route/detail); Link preview → T1 + T4; Resume-from-notification → T6; version/branch/release → T7 + release step (handled outside the plan by the operator). ✅
- **Placeholder scan:** Test bodies whose DB/Hive setup must match existing tests are flagged with explicit "copy from existing test" notes (the in-memory `AppDatabase`/Hive constructors are project-specific and must not be guessed). All implementation code is complete.
- **Type consistency:** `update(...)`, `LinkPreviewService.fetchTitle`, `parseHtmlTitle`, `searchSnapshots`, `NotificationAction{id,title}`, `onTap(actionId,payload)`, `onAppPaused(activeSnapshotId)` are used consistently across tasks.

## Notes for the executor

- After ARB edits always run `flutter gen-l10n` (or a build) before `flutter analyze`, or `AppLocalizations` getters won't exist.
- Some test scaffolding (in-memory `AppDatabase`, Hive box, provider overrides for the detail screen) must be copied from the nearest existing test rather than invented — those constructors are project-specific.
- Do **not** start Phase 7B (push) — it is a separate, credential-gated spec.
