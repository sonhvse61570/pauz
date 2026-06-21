# Phase 3C-i — Snapshot Links Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let users attach `{label, url}` links to a snapshot in the create form and open them from the detail screen via `url_launcher`.

**Architecture:** Extend the existing `SnapshotDraft` + `SnapshotForm` with an inline link-rows section; thread the cleaned `List<SnapshotLink>` through the unchanged `SnapshotRepository.create(links:)` path. The detail screen decodes `snapshot.links` and opens taps through an injectable `launchUrlProvider` (real `url_launcher`, fake in tests).

**Tech Stack:** Flutter, Riverpod, url_launcher, gen-l10n.

## Global Constraints

- Flutter 3.44.2 (`.fvmrc`), Dart `^3.12.2`. All artifacts (code, comments, commit messages, docs) in English; Vietnamese only inside `app_vi.arb` values.
- `url` is required to keep a link row; `label` is optional. On save, drop empty-url rows; an empty label falls back to the url string.
- Reuse the existing `SnapshotLink {label, url}` + `encodeLinks`/`decodeLinks` (`lib/data/local/converters.dart`) and `SnapshotRepository.create(... List<SnapshotLink> links)`. Do not change the DB schema.
- The detail tap path goes through `launchUrlProvider` so it is testable without a platform channel.
- CI gate (keep green): `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`.
- Work on branch `feature/3c-links` (already created off `develop`); final PR targets `develop`.

---

### Task 1: Add url_launcher + Android queries

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces: `package:url_launcher/url_launcher.dart` importable; Android able to resolve http/https VIEW intents.

- [ ] **Step 1: Add the dependency**

In `pubspec.yaml` under `dependencies:` (after `connectivity_plus`), add:

```yaml
  url_launcher: ^6.3.0
```

- [ ] **Step 2: Install + verify**

Run: `flutter pub get && flutter analyze --fatal-infos`
Expected: resolves; "No issues found!". If `^6.3.0` does not resolve against the pinned SDK, use the latest version that does and report it.

- [ ] **Step 3: Add http/https queries to the Android manifest**

In `android/app/src/main/AndroidManifest.xml`, inside the existing `<queries> ... </queries>` element (which already contains the `PROCESS_TEXT` intent), add:

```xml
        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="https"/>
        </intent>
        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="http"/>
        </intent>
```

- [ ] **Step 4: Verify XML**

Run: `xmllint --noout android/app/src/main/AndroidManifest.xml && echo OK`
Expected: `OK`.

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml
git commit -m "build: add url_launcher + android http/https queries"
```
(`pubspec.lock` may be git-ignored; if `git add` reports nothing for it, that's fine.)

---

### Task 2: Localization strings

**Files:**
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Regenerate: `lib/l10n/app_localizations*.dart`

**Interfaces:**
- Produces: `AppLocalizations` getters `createLinks`, `createAddLink`, `linkLabelHint`, `linkUrlHint`, `detailLinks`, `linkOpenError`.

- [ ] **Step 1: Add to `lib/l10n/app_en.arb`** (comma after the current last entry; valid JSON)

```json
  "createLinks": "Links",
  "createAddLink": "Add link",
  "linkLabelHint": "Label (optional)",
  "linkUrlHint": "URL",
  "detailLinks": "Links",
  "linkOpenError": "Couldn't open this link."
```

- [ ] **Step 2: Add to `lib/l10n/app_vi.arb`**

```json
  "createLinks": "Liên kết",
  "createAddLink": "Thêm liên kết",
  "linkLabelHint": "Nhãn (tùy chọn)",
  "linkUrlHint": "URL",
  "detailLinks": "Liên kết",
  "linkOpenError": "Không mở được liên kết này."
```

- [ ] **Step 3: Regenerate + verify**

Run: `flutter gen-l10n && flutter analyze --fatal-infos`
Expected: regenerates the localizations with the 6 getters; "No issues found!".

- [ ] **Step 4: Commit**

```bash
git add lib/l10n/app_en.arb lib/l10n/app_vi.arb lib/l10n/app_localizations*.dart
git commit -m "i18n: snapshot link strings (en, vi)"
```

---

### Task 3: Capture links in the create form

**Files:**
- Modify: `lib/features/snapshot/widgets/snapshot_form.dart`
- Modify: `lib/features/snapshot/snapshot_create_screen.dart`
- Test: `test/features/snapshot_links_form_test.dart`

**Interfaces:**
- Consumes: `SnapshotLink` (`lib/data/local/converters.dart`), the link strings (Task 2).
- Produces: `SnapshotDraft` gains `List<SnapshotLink> links` (default `const []`); the form emits links; the create screen passes them to `create(links:)`.

- [ ] **Step 1: Write the failing widget test**

```dart
// test/features/snapshot_links_form_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/converters.dart';
import 'package:pauz/features/snapshot/widgets/snapshot_form.dart';
import 'package:pauz/l10n/app_localizations.dart';

Future<SnapshotDraft> _fillAndSave(
  WidgetTester tester, {
  required String task,
  List<({String label, String url})> links = const [],
}) async {
  late SnapshotDraft captured;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SnapshotForm(onSave: (d) => captured = d)),
    ),
  );
  await tester.enterText(find.byKey(const Key('field_task')), task);
  for (var i = 0; i < links.length; i++) {
    await tester.tap(find.byKey(const Key('add_link')));
    await tester.pump();
    await tester.enterText(find.byKey(Key('link_label_$i')), links[i].label);
    await tester.enterText(find.byKey(Key('link_url_$i')), links[i].url);
  }
  await tester.tap(find.byKey(const Key('save_snapshot')));
  await tester.pump();
  return captured;
}

void main() {
  testWidgets('a filled link row is captured in the draft', (tester) async {
    final d = await _fillAndSave(
      tester,
      task: 'Ship it',
      links: [(label: 'PR', url: 'https://x/pr/1')],
    );
    expect(d.links, [const SnapshotLink(label: 'PR', url: 'https://x/pr/1')]);
  });

  testWidgets('an empty-url row is dropped', (tester) async {
    final d = await _fillAndSave(
      tester,
      task: 'T',
      links: [(label: 'lonely', url: '')],
    );
    expect(d.links, isEmpty);
  });

  testWidgets('an empty label falls back to the url', (tester) async {
    final d = await _fillAndSave(
      tester,
      task: 'T',
      links: [(label: '', url: 'https://x')],
    );
    expect(d.links, [const SnapshotLink(label: 'https://x', url: 'https://x')]);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/snapshot_links_form_test.dart`
Expected: FAIL — no `add_link` key / `SnapshotDraft.links` not defined.

- [ ] **Step 3: Add `links` to `SnapshotDraft` and the import** (in `snapshot_form.dart`)

Add the import at the top:

```dart
import '../../../data/local/converters.dart';
```

Replace the `SnapshotDraft` class with:

```dart
class SnapshotDraft {
  const SnapshotDraft({
    required this.task,
    this.progress,
    this.nextStep,
    this.tags = const [],
    this.links = const [],
  });
  final String task;
  final String? progress;
  final String? nextStep;
  final List<String> tags;
  final List<SnapshotLink> links;
}
```

- [ ] **Step 4: Add link-row state + the section to the form**

In `_SnapshotFormState`, add the field:

```dart
  final _linkRows = <({TextEditingController label, TextEditingController url})>[];
```

Add the helpers:

```dart
  void _addLinkRow() => setState(
    () => _linkRows.add(
      (label: TextEditingController(), url: TextEditingController()),
    ),
  );

  void _removeLinkRow(int i) => setState(() {
    _linkRows[i].label.dispose();
    _linkRows[i].url.dispose();
    _linkRows.removeAt(i);
  });
```

Extend `dispose()` to also dispose the link controllers (keep the existing disposes):

```dart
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
```

In `_save()`, build the links and add them to the draft:

```dart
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
      ),
    );
  }
```

In `build`, insert this between the `TagPicker` block and the `const SizedBox(height: 24)` that precedes the save button:

```dart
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
```

- [ ] **Step 5: Wire the create screen to pass links**

In `lib/features/snapshot/snapshot_create_screen.dart`, in `_save`, add `links: d.links,` to the `.create(...)` call (alongside `task`, `progress`, `nextStep`, `tags`):

```dart
      final id = await ref
          .read(snapshotRepositoryProvider)
          .create(
            task: d.task,
            progress: d.progress,
            nextStep: d.nextStep,
            tags: d.tags,
            links: d.links,
          );
```

- [ ] **Step 6: Run the test + suite**

Run: `flutter test test/features/snapshot_links_form_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: the new test passes; analyze clean; full suite green.

- [ ] **Step 7: Commit**

```bash
git add lib/features/snapshot/widgets/snapshot_form.dart lib/features/snapshot/snapshot_create_screen.dart test/features/snapshot_links_form_test.dart
git commit -m "feat: capture snapshot links in the create form"
```

---

### Task 4: Open links on the detail screen

**Files:**
- Modify: `lib/providers/providers.dart`
- Modify: `lib/features/snapshot/snapshot_detail_screen.dart`
- Test: `test/features/snapshot_links_detail_test.dart`

**Interfaces:**
- Consumes: `launchUrlProvider` (added here), `decodeLinks` (`lib/data/local/converters.dart`), `snapshotByIdProvider` (existing `StreamProvider.autoDispose.family<Snapshot?, String>`), the link strings (Task 2).
- Produces: `launchUrlProvider` (`Provider<Future<bool> Function(Uri)>`).

- [ ] **Step 1: Write the failing widget test**

```dart
// test/features/snapshot_links_detail_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/snapshot/snapshot_detail_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

Snapshot withLinks(String linksJson) => Snapshot(
  id: 'x',
  userId: 'u',
  task: 'Task',
  tags: '[]',
  links: linksJson,
  status: 'active',
  createdAt: 1000,
  updatedAt: 1000,
  resumedAt: null,
  isSynced: false,
);

void main() {
  testWidgets('renders link tiles and launches on tap', (tester) async {
    final launched = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          snapshotByIdProvider(
            'x',
          ).overrideWith((ref) => Stream.value(withLinks('[{"label":"PR","url":"https://x/pr"}]'))),
          launchUrlProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SnapshotDetailScreen(id: 'x'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PR'), findsOneWidget);
    await tester.tap(find.byKey(const Key('link_https://x/pr')));
    await tester.pump();
    expect(launched, [Uri.parse('https://x/pr')]);
  });

  testWidgets('shows an error snackbar when the launch fails', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          snapshotByIdProvider(
            'x',
          ).overrideWith((ref) => Stream.value(withLinks('[{"label":"PR","url":"https://x/pr"}]'))),
          launchUrlProvider.overrideWithValue((uri) async => false),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SnapshotDetailScreen(id: 'x'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('link_https://x/pr')));
    await tester.pump();
    expect(find.text("Couldn't open this link."), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/snapshot_links_detail_test.dart`
Expected: FAIL — `launchUrlProvider` not defined / no link tile.

- [ ] **Step 3: Add `launchUrlProvider`** (in `lib/providers/providers.dart`)

Add the import with the other package imports at the top:

```dart
import 'package:url_launcher/url_launcher.dart';
```

Append at the end of the file:

```dart
/// Injectable URL launcher so detail-screen taps are testable without the
/// platform channel. Returns whether the launch succeeded.
final launchUrlProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
```

- [ ] **Step 4: Render the links section on the detail screen**

In `lib/features/snapshot/snapshot_detail_screen.dart`, add the import:

```dart
import '../../data/local/converters.dart';
```

Insert this block immediately before the `const Spacer(),` in the `data:` builder's `Column` (after the `nextStep` block):

```dart
                ...() {
                  final links = decodeLinks(s.links);
                  if (links.isEmpty) return const <Widget>[];
                  return [
                    const SizedBox(height: 24),
                    Text(
                      t.detailLinks.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final link in links)
                      ListTile(
                        key: Key('link_${link.url}'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.link, size: 20),
                        title: Text(link.label),
                        onTap: () async {
                          final launch = ref.read(launchUrlProvider);
                          final messenger = ScaffoldMessenger.of(context);
                          var ok = false;
                          try {
                            ok = await launch(Uri.parse(link.url));
                          } catch (_) {
                            ok = false;
                          }
                          if (!ok) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(t.linkOpenError)),
                            );
                          }
                        },
                      ),
                  ];
                }(),
```

- [ ] **Step 5: Run the test + suite**

Run: `flutter test test/features/snapshot_links_detail_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: the new test passes; analyze clean; full suite green.

- [ ] **Step 6: Commit**

```bash
git add lib/providers/providers.dart lib/features/snapshot/snapshot_detail_screen.dart test/features/snapshot_links_detail_test.dart
git commit -m "feat: show and open snapshot links on the detail screen"
```

---

### Task 5: Finish — full gate + PR

- [ ] **Step 1: Format + gate**

Run: `dart format .` then `dart format --output=none --set-exit-if-changed .`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: format clean; analyze clean; all tests pass.

- [ ] **Step 2: Commit any formatting**

```bash
git add -A && git commit -m "style: format snapshot links code" || echo "nothing to format"
```

- [ ] **Step 3: Push + open PR to develop**

```bash
git push -u origin feature/3c-links
gh pr create --base develop --head feature/3c-links \
  --title "feat: Phase 3C-i — snapshot links" \
  --body "Implements docs/superpowers/specs/2026-06-21-phase3c-links-design.md: capture {label,url} links in the create form and open them from the detail screen via an injectable url_launcher. No schema change; Projects (Part B) is a later spec."
```

- [ ] **Step 4: Confirm CI green**

Run: `gh pr checks --watch`
Expected: "Format, analyze & test" passes.

---

## Self-Review

**1. Spec coverage:**
- url_launcher + Android queries → Task 1. ✅
- Inline link rows, url-required/label-optional, empty-label→url → Task 3 (form + `_save` + tests for all three cases). ✅
- Create screen passes links → Task 3 Step 5. ✅
- launchUrlProvider injectable → Task 4 Step 3. ✅
- Detail renders + opens links, error snackbar → Task 4 (block + tests for launch + failure). ✅
- Strings en+vi → Task 2. ✅
- Tests: form (3 cases) + detail (render/tap + failure) → Tasks 3, 4. ✅

**2. Placeholder scan:** No TBD/TODO; every code step has complete code. ✅

**3. Type consistency:** `SnapshotDraft.links` (List<SnapshotLink>) defined in Task 3 and consumed in Task 3 Step 5; `launchUrlProvider` (`Future<bool> Function(Uri)`) defined in Task 4 Step 3, overridden in Task 4 tests; `decodeLinks`/`SnapshotLink` from the existing converters used consistently; widget keys (`add_link`, `link_label_$i`, `link_url_$i`, `link_${url}`) match between the form/detail code and their tests. ✅

**Layout note:** the detail screen keeps its existing `Column` + `Spacer` (non-scrolling); the links section is added before the `Spacer`. Consistent with the screen's current design — a large number of links could overflow, same as long progress/next-step text already can. A scroll refactor is out of scope.
