# Phase 5 — Compliance & Launch Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship the App-Store / GDPR compliance blockers — in-app account deletion, data export, an opt-in analytics consent gate, and a privacy-policy doc.

**Architecture:** Follows the existing Riverpod + Drift + Supabase-edge-function patterns. A consent flag in the shared `settings` Hive box gates the `analyticsProvider` (Noop until granted). Account deletion calls a new service-role edge function (`delete-account`) that cascade-deletes the auth user, then the client wipes local Drift + Hive + PostHog identity. Export reads Drift (offline-safe) → JSON → native share sheet.

**Tech Stack:** Flutter, Riverpod, Drift, Hive, Supabase (Deno edge functions), PostHog, `share_plus`, `path_provider`, `flutter gen-l10n`.

## Global Constraints

- **No co-author trailer** in any git commit.
- **All artifacts in English** (code, comments, docs, commit messages).
- **i18n:** every new user-facing string is an ARB key across all 6 locales — `app_en.arb`, `app_vi.arb`, `app_zh.arb`, `app_ja.arb`, `app_es.arb`, `app_he.arb`. en + vi authored during the feature task; zh/ja/es/he completed in Task 8. No hardcoded UI strings.
- **Privacy:** analytics never receives snapshot content (task/progress/next_step/notes) — only behavioural counts/flags. Matches `docs/core/13-analytics-monitoring.md`.
- **Analytics default OFF:** `analytics_consent` defaults to `false`; nothing is captured before the user opts in.
- **Run `dart format .`** before every commit; **`flutter analyze`** must be clean.
- **Code generation:** after editing `lib/data/local/database.dart`, run `dart run build_runner build --delete-conflicting-outputs`. After editing ARB files, run `flutter gen-l10n`.
- **Branch:** `feature/phase-5-compliance` (already created).

---

### Task 1: Analytics consent gate (service + providers)

Build the foundational consent flag and make `analyticsProvider` consent-aware. This is wired first because Tasks 2, 4, 5, 6 depend on the providers.

**Files:**
- Create: `lib/services/consent_service.dart`
- Modify: `lib/providers/providers.dart` (add `consentServiceProvider`, `analyticsConsentProvider`; change `analyticsProvider`)
- Modify: `lib/bootstrap.dart` (disable PostHog at startup when consent not granted)
- Modify: `lib/app/env.dart` (add `Env.test` constructor — see Step 5 note)
- Test: `test/services/consent_service_test.dart`, `test/data/consent_gate_test.dart`

**Interfaces:**
- Produces:
  - `class ConsentService { ConsentService(Box<String> box); bool isGranted(); Future<void> set(bool value); }`
  - `consentServiceProvider` → `Provider<ConsentService>`
  - `analyticsConsentProvider` → `NotifierProvider<AnalyticsConsentNotifier, bool>` with `Future<void> set(bool)`
  - `analyticsProvider` now returns `PostHogAnalytics` only when `Env.posthogApiKey` non-empty **AND** consent true.
- Consumes: `settingsBoxProvider`, `envProvider`, `analyticsProvider` (existing).

- [ ] **Step 1: Write the failing ConsentService test**

```dart
// test/services/consent_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/consent_service.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_consent_test');
    box = await Hive.openBox<String>('consent_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  test('defaults to false when unset', () {
    expect(ConsentService(box).isGranted(), isFalse);
  });

  test('persists and reads back granted state', () async {
    final s = ConsentService(box);
    await s.set(true);
    expect(s.isGranted(), isTrue);
    expect(ConsentService(box).isGranted(), isTrue); // survives new instance
    await s.set(false);
    expect(s.isGranted(), isFalse);
  });
}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/services/consent_service_test.dart`
Expected: FAIL — `consent_service.dart` not found / `ConsentService` undefined.

- [ ] **Step 3: Implement ConsentService**

```dart
// lib/services/consent_service.dart
import 'package:hive/hive.dart';

/// Persists the user's analytics-consent choice in the shared `settings` box.
/// Default is **false** — no behavioural analytics until the user opts in.
class ConsentService {
  ConsentService(this._box);

  static const _key = 'analytics_consent';
  final Box<String> _box;

  bool isGranted() => _box.get(_key) == 'true';

  Future<void> set(bool value) => _box.put(_key, value ? 'true' : 'false');
}
```

- [ ] **Step 4: Run it to verify it passes**

Run: `flutter test test/services/consent_service_test.dart`
Expected: PASS.

- [ ] **Step 5: Write the failing consent-gate test**

```dart
// test/data/consent_gate_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/app/env.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/analytics.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_consent_gate_test');
    box = await Hive.openBox<String>('consent_gate_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  ProviderContainer make(Env env) {
    final c = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(env),
        settingsBoxProvider.overrideWithValue(box),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('Noop when key empty even if consent granted', () async {
    await box.put('analytics_consent', 'true');
    final c = make(const Env.dev()); // dev has empty key in tests
    expect(c.read(analyticsProvider), isA<NoopAnalytics>());
  });

  test('Noop when key present but consent not granted', () {
    final c = make(const Env.test(posthogApiKey: 'phc_test'));
    expect(c.read(analyticsProvider), isA<NoopAnalytics>());
  });

  test('PostHog when key present and consent granted', () async {
    await box.put('analytics_consent', 'true');
    final c = make(const Env.test(posthogApiKey: 'phc_test'));
    expect(c.read(analyticsProvider), isA<PostHogAnalytics>());
  });
}
```

> **Required first:** `Env` has only `Env.dev/qc/prod` (the `Env._` ctor is private to the file, so a test can't subclass or call it). Add a test-only named constructor to `lib/app/env.dart` so a test can supply a non-empty key. Insert after `Env.prod()`:
>
> ```dart
>   /// Test-only: lets unit tests vary individual fields. Not used at runtime.
>   const Env.test({
>     this.flavor = Flavor.dev,
>     this.appName = 'Pauz Test',
>     this.bannerColor = const Color(0xFFB7472A),
>     this.supabaseUrl = '',
>     this.supabaseAnonKey = '',
>     this.appGroupId = 'group.app.pauz.test',
>     this.posthogApiKey = '',
>     this.posthogHost = 'https://us.i.posthog.com',
>     this.sentryDsn = '',
>   });
> ```
>
> The fields are already `final` and initialised by the other ctors, so this just adds another initialiser path — `flutter analyze` stays clean.

- [ ] **Step 6: Run it to verify it fails**

Run: `flutter test test/data/consent_gate_test.dart`
Expected: FAIL — `analyticsProvider` ignores consent (returns PostHog or Noop based only on key), and/or `Env.test` undefined.

- [ ] **Step 7: Make analyticsProvider consent-aware + add consent providers**

In `lib/providers/providers.dart`, add the import and replace the existing `analyticsProvider`:

```dart
import '../services/consent_service.dart';
// ...

final consentServiceProvider = Provider<ConsentService>(
  (ref) => ConsentService(ref.watch(settingsBoxProvider)),
);

/// PostHog only when a key is configured AND the user has opted in. Watching
/// consent means flipping it rebuilds this provider and every emit point picks
/// up the new instance automatically.
final analyticsProvider = Provider<Analytics>((ref) {
  final hasKey = ref.watch(envProvider).posthogApiKey.isNotEmpty;
  final consent = ref.watch(analyticsConsentProvider);
  return (hasKey && consent) ? PostHogAnalytics() : NoopAnalytics();
});

/// Reactive view of the analytics-consent flag for the onboarding slide and the
/// Settings switch. Toggling also starts/stops the PostHog SDK so nothing is
/// captured while consent is withdrawn.
class AnalyticsConsentNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(consentServiceProvider).isGranted();

  Future<void> set(bool value) async {
    await ref.read(consentServiceProvider).set(value);
    final hasKey = ref.read(envProvider).posthogApiKey.isNotEmpty;
    if (hasKey) {
      if (value) {
        await Posthog().enable();
      } else {
        await Posthog().disable();
        await Posthog().reset();
      }
    }
    state = value;
  }
}

final analyticsConsentProvider =
    NotifierProvider<AnalyticsConsentNotifier, bool>(
  AnalyticsConsentNotifier.new,
);
```

Add `import 'package:posthog_flutter/posthog_flutter.dart';` at the top of `providers.dart` if not already present.

- [ ] **Step 8: Disable PostHog at startup when consent absent**

In `lib/bootstrap.dart`, inside the `if (env.posthogApiKey.isNotEmpty)` block, after `await Posthog().setup(config);` add:

```dart
    // GDPR: nothing is captured until the user opts in (default false).
    if (settingsBox.get('analytics_consent') != 'true') {
      await Posthog().disable();
    }
```

- [ ] **Step 9: Run consent-gate test + full analytics suite to verify pass**

Run: `flutter test test/data/consent_gate_test.dart test/data/analytics_provider_test.dart test/services/analytics_test.dart`
Expected: PASS. (The pre-existing `analytics_provider_test.dart` still passes — dev key empty → Noop regardless of consent.)

- [ ] **Step 10: Format, analyze, commit**

```bash
dart format .
flutter analyze
git add lib/services/consent_service.dart lib/providers/providers.dart lib/bootstrap.dart lib/app/env.dart test/services/consent_service_test.dart test/data/consent_gate_test.dart
git commit -m "feat(phase5): analytics consent gate (opt-in, default off)"
```

---

### Task 2: Consent slide in onboarding + Settings analytics toggle

**Files:**
- Modify: `lib/features/onboarding/onboarding_screen.dart` (insert consent slide; bump `_lastIndex`)
- Modify: `lib/features/settings/settings_screen.dart` (add analytics `SwitchListTile`)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb` (new keys, en + vi)
- Test: `test/features/onboarding_consent_test.dart`

**Interfaces:**
- Consumes: `analyticsConsentProvider` (Task 1).
- Produces: ARB keys `onbConsentTitle`, `onbConsentBody`, `onbConsentAllow`, `onbConsentDecline`, `settingsAnalytics`, `settingsAnalyticsSubtitle`.

- [ ] **Step 1: Add en + vi ARB keys**

In `lib/l10n/app_en.arb` add (keep file valid JSON, follow existing key style):

```json
  "onbConsentTitle": "Help improve Pauz",
  "onbConsentBody": "Share anonymous usage stats so we can make Pauz better. We never collect the contents of your snapshots. You can change this anytime in Settings.",
  "onbConsentAllow": "Allow analytics",
  "onbConsentDecline": "No thanks",
  "settingsAnalytics": "Share usage analytics",
  "settingsAnalyticsSubtitle": "Anonymous events only — never your snapshot content.",
```

In `lib/l10n/app_vi.arb` add the Vietnamese equivalents:

```json
  "onbConsentTitle": "Giúp cải thiện Pauz",
  "onbConsentBody": "Chia sẻ số liệu sử dụng ẩn danh để chúng tôi cải thiện Pauz. Chúng tôi không bao giờ thu thập nội dung snapshot của bạn. Bạn có thể đổi lựa chọn này bất cứ lúc nào trong Cài đặt.",
  "onbConsentAllow": "Cho phép phân tích",
  "onbConsentDecline": "Không, cảm ơn",
  "settingsAnalytics": "Chia sẻ dữ liệu sử dụng",
  "settingsAnalyticsSubtitle": "Chỉ sự kiện ẩn danh — không bao giờ là nội dung snapshot.",
```

Run: `flutter gen-l10n`
Expected: succeeds; `t.onbConsentTitle` etc. now exist.

- [ ] **Step 2: Write the failing onboarding consent test**

```dart
// test/features/onboarding_consent_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/app/env.dart';
import 'package:pauz/features/onboarding/onboarding_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_onb_consent_test');
    box = await Hive.openBox<String>('onb_consent_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(const Env.dev()),
          settingsBoxProvider.overrideWithValue(box),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Allow on the consent slide grants consent', (tester) async {
    await pump(tester);
    // Advance to the consent slide (slides 0,1,2 → consent at index 3).
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('onb_next')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('onb_consent_allow')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onb_consent_allow')));
    await tester.pumpAndSettle();
    expect(box.get('analytics_consent'), 'true');
  });

  testWidgets('Decline leaves consent off', (tester) async {
    await pump(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('onb_next')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('onb_consent_decline')));
    await tester.pumpAndSettle();
    expect(box.get('analytics_consent'), anyOf(isNull, 'false'));
  });
}
```

- [ ] **Step 3: Run it to verify it fails**

Run: `flutter test test/features/onboarding_consent_test.dart`
Expected: FAIL — `onb_consent_allow` key not found.

- [ ] **Step 4: Insert the consent slide**

In `lib/features/onboarding/onboarding_screen.dart`:

1. Change `static const _lastIndex = 3;` → `static const _lastIndex = 4;` and update its comment to `// Pages 0..2 slides; 3 = analytics consent; 4 = notification pre-permission.`
2. The `PageView` currently renders `[...slides, _PermissionView(...)]`. Insert a consent page between them. Replace the `children:` of the `PageView` with:

```dart
                children: [
                  for (final s in slides) _SlideView(slide: s),
                  _ConsentView(
                    title: t.onbConsentTitle,
                    body: t.onbConsentBody,
                    allowLabel: t.onbConsentAllow,
                    declineLabel: t.onbConsentDecline,
                    onChoose: (allow) async {
                      await ref
                          .read(analyticsConsentProvider.notifier)
                          .set(allow);
                      _next();
                    },
                  ),
                  _PermissionView(title: t.onbPermTitle, body: t.onbPermBody),
                ],
```

3. The bottom button currently shows `onb_next` while `_page < _lastIndex` and the reminder buttons at `_lastIndex`. The consent page (index 3) provides its own Allow/Decline buttons, so hide the generic Next there. Change the bottom-button condition from `_page < _lastIndex ? <Next> : <reminder buttons>` to:

```dart
              child: _page == 3
                  ? const SizedBox.shrink() // consent slide has its own buttons
                  : _page < _lastIndex
                      ? SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const Key('onb_next'),
                            onPressed: _next,
                            child: Text(t.onbNext),
                          ),
                        )
                      : Column( /* existing reminder Column unchanged */ ),
```

(Leave the existing reminder `Column(children: [...])` exactly as-is in the final branch.)

4. Add the `_ConsentView` widget at the bottom of the file, mirroring `_PermissionView`'s style:

```dart
class _ConsentView extends StatelessWidget {
  const _ConsentView({
    required this.title,
    required this.body,
    required this.allowLabel,
    required this.declineLabel,
    required this.onChoose,
  });

  final String title;
  final String body;
  final String allowLabel;
  final String declineLabel;
  final ValueChanged<bool> onChoose;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.insights_outlined, size: 72, color: AppColors.primary),
          const SizedBox(height: 32),
          Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(body, style: text.bodyLarge, textAlign: TextAlign.center),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('onb_consent_allow'),
              onPressed: () => onChoose(true),
              child: Text(allowLabel),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('onb_consent_decline'),
            onPressed: () => onChoose(false),
            child: Text(declineLabel),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Run onboarding tests (new + existing) to verify pass**

Run: `flutter test test/features/onboarding_consent_test.dart test/features/onboarding_screen_test.dart test/features/onboarding_redirect_test.dart test/features/onboarding_rtl_test.dart`
Expected: PASS. If `onboarding_screen_test.dart` asserts a specific dot count or `_lastIndex`-dependent flow, update that test to the new 5-page count (the extra consent page is expected).

- [ ] **Step 6: Add the Settings analytics toggle**

In `lib/features/settings/settings_screen.dart`, add after the language `ListTile` + its `Divider`:

```dart
          SwitchListTile(
            key: const Key('settings_analytics'),
            secondary: const Icon(Icons.insights_outlined),
            title: Text(t.settingsAnalytics),
            subtitle: Text(t.settingsAnalyticsSubtitle),
            value: ref.watch(analyticsConsentProvider),
            onChanged: (v) =>
                ref.read(analyticsConsentProvider.notifier).set(v),
          ),
          const Divider(height: 0),
```

- [ ] **Step 7: Run the settings tests to verify pass**

Run: `flutter test test/features/settings_reminders_test.dart`
Expected: PASS (existing settings test unaffected). If it pumps `SettingsScreen` with a `ProviderScope`, ensure `settingsBoxProvider` is overridden there — it already is for reminders.

- [ ] **Step 8: Format, analyze, commit**

```bash
dart format .
flutter analyze
git add lib/features/onboarding/onboarding_screen.dart lib/features/settings/settings_screen.dart lib/l10n/app_en.arb lib/l10n/app_vi.arb test/features/onboarding_consent_test.dart
git commit -m "feat(phase5): analytics consent slide in onboarding + settings toggle"
```

---

### Task 3: Local DB primitives — wipe() and one-shot reads

These back both account deletion (Task 4) and export (Task 6).

**Files:**
- Modify: `lib/data/local/database.dart` (add `wipe()`, `getAllSnapshots()`, `getAllProjects()`)
- Test: `test/data/wipe_export_db_test.dart`

**Interfaces:**
- Produces (on `AppDatabase`):
  - `Future<void> wipe()` — clears `snapshots`, `syncQueue`, `projects` in one transaction.
  - `Future<List<Snapshot>> getAllSnapshots()`
  - `Future<List<Project>> getAllProjects()`

- [ ] **Step 1: Write the failing DB test**

```dart
// test/data/wipe_export_db_test.dart
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  SnapshotsCompanion snap(String id) => SnapshotsCompanion.insert(
    id: id,
    userId: 'u1',
    task: 'task-$id',
    createdAt: 1,
    updatedAt: 1,
  );

  test('getAllSnapshots / getAllProjects return inserted rows', () async {
    await db.insertSnapshot(snap('a'));
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1', userId: 'u1', name: 'Proj', createdAt: 1, updatedAt: 1,
      ),
    );
    expect((await db.getAllSnapshots()).length, 1);
    expect((await db.getAllProjects()).length, 1);
  });

  test('wipe clears all tables', () async {
    await db.insertSnapshot(snap('a'));
    await db.enqueue(
      SyncQueueCompanion.insert(
        operation: 'upsert', syncTableName: 'snapshots',
        rowId: 'a', payload: '{}', createdAt: 1,
      ),
    );
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1', userId: 'u1', name: 'Proj', createdAt: 1, updatedAt: 1,
      ),
    );
    await db.wipe();
    expect(await db.getAllSnapshots(), isEmpty);
    expect(await db.getAllProjects(), isEmpty);
    expect(await db.getPendingSyncOps(), isEmpty);
  });
}
```

> Verify the exact required fields of `SnapshotsCompanion.insert` / `ProjectsCompanion.insert` against `database.g.dart` (generated). The columns are listed in `lib/data/local/database.dart:10-49`; non-nullable, no-default columns are required. Adjust the helper if generation requires more.

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/data/wipe_export_db_test.dart`
Expected: FAIL — `wipe`/`getAllSnapshots`/`getAllProjects` undefined.

- [ ] **Step 3: Implement the three methods**

Add to `class AppDatabase` in `lib/data/local/database.dart` (e.g. after `watchAllSnapshots`):

```dart
  Future<List<Snapshot>> getAllSnapshots() {
    return (select(snapshots)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<List<Project>> getAllProjects() {
    return (select(projects)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
  }

  /// Removes every locally-stored row. Used after server-side account deletion.
  Future<void> wipe() => transaction(() async {
    await delete(snapshots).go();
    await delete(syncQueue).go();
    await delete(projects).go();
  });
```

- [ ] **Step 4: Regenerate (no schema change, but safe) and run the test**

Run: `dart run build_runner build --delete-conflicting-outputs && flutter test test/data/wipe_export_db_test.dart`
Expected: PASS.

- [ ] **Step 5: Format, analyze, commit**

```bash
dart format .
flutter analyze
git add lib/data/local/database.dart test/data/wipe_export_db_test.dart
git commit -m "feat(phase5): AppDatabase.wipe() + one-shot getAll reads"
```

---

### Task 4: Account deletion — edge function + AccountService

**Files:**
- Create: `supabase/functions/delete-account/index.ts`
- Create: `lib/services/account_service.dart`
- Modify: `lib/providers/providers.dart` (add `accountServiceProvider`)
- Test: `test/services/account_service_test.dart`

**Interfaces:**
- Produces:
  - `class AccountService { AccountService({required Future<void> Function() deleteRemote, required AppDatabase db, required Box<String> settingsBox, required Analytics analytics, required Future<void> Function() signOut}); Future<void> deleteAccount(); }` — `deleteRemote` and `signOut` are injected callbacks so the service is unit-testable without a live Supabase; the provider wires them to `functions.invoke('delete-account')` and `auth.signOut`.
  - `accountServiceProvider` → `Provider<AccountService>`
- Consumes: `database.wipe()` (Task 3), `supabaseClientProvider`, `databaseProvider`, `settingsBoxProvider`, `analyticsProvider`, `supabaseAuthProvider`.

- [ ] **Step 1: Create the edge function**

```typescript
// supabase/functions/delete-account/index.ts
//
// Pauz — delete-account edge function
//
// Permanently deletes the caller's account. The caller's JWT identifies the
// user; a service-role client then deletes the auth user. FK `on delete
// cascade` (supabase/migrations/0001_phase2_schema.sql) removes their snapshots
// and projects server-side. The service-role key lives in Supabase secrets and
// is never exposed to the client.
//
// Request:  POST (no body needed) with Authorization: Bearer <jwt>
// Response: { "ok": true } | { "error": string }

import { createClient } from 'jsr:@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: cors });
  }

  try {
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      return json({ error: 'missing authorization' }, 401);
    }

    // Resolve the caller from their JWT via an RLS-scoped client.
    const caller = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } },
    );
    const { data: userData, error: userErr } = await caller.auth.getUser();
    if (userErr || !userData.user) {
      return json({ error: 'invalid session' }, 401);
    }
    const userId = userData.user.id;

    // Service-role client to delete the auth user (cascades to user data).
    const admin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );
    const { error: delErr } = await admin.auth.admin.deleteUser(userId);
    if (delErr) {
      return json({ error: delErr.message }, 500);
    }

    return json({ ok: true }, 200);
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});

function json(payload: unknown, status: number): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...cors, 'content-type': 'application/json' },
  });
}
```

- [ ] **Step 2: Write the failing AccountService test**

```dart
// test/services/account_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/services/account_service.dart';
import 'package:pauz/services/analytics.dart';
import 'package:drift/native.dart';

class _RecordingAnalytics implements Analytics {
  int resets = 0;
  @override
  void reset() => resets++;
  @override
  void setUser(String? id) {}
  @override
  void track(String event, [Map<String, Object?> props = const {}]) {}
}

void main() {
  late AppDatabase db;
  late Box<String> box;
  late _RecordingAnalytics analytics;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    Hive.init('./.dart_tool/hive_account_test');
    box = await Hive.openBox<String>('account_settings');
    await box.clear();
    await box.put('onboarding_done', 'true');
    analytics = _RecordingAnalytics();
  });
  tearDown(() async {
    await db.close();
    await box.clear();
  });

  test('successful delete wipes local state in order', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'a', userId: 'u1', task: 't', createdAt: 1, updatedAt: 1,
      ),
    );
    var signedOut = false;
    final service = AccountService(
      deleteRemote: () async {}, // success
      db: db,
      settingsBox: box,
      analytics: analytics,
      signOut: () async => signedOut = true,
    );

    await service.deleteAccount();

    expect(await db.getAllSnapshots(), isEmpty);
    expect(box.isEmpty, isTrue);
    expect(analytics.resets, 1);
    expect(signedOut, isTrue);
  });

  test('failed remote delete leaves local data intact', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'a', userId: 'u1', task: 't', createdAt: 1, updatedAt: 1,
      ),
    );
    var signedOut = false;
    final service = AccountService(
      deleteRemote: () async => throw Exception('server 500'),
      db: db,
      settingsBox: box,
      analytics: analytics,
      signOut: () async => signedOut = true,
    );

    await expectLater(service.deleteAccount(), throwsException);
    expect(await db.getAllSnapshots(), isNotEmpty); // untouched
    expect(box.isNotEmpty, isTrue);
    expect(signedOut, isFalse);
  });
}
```

> **Design note:** to keep the service unit-testable without a live Supabase, `AccountService` takes injectable `deleteRemote` and `signOut` callbacks. The provider wires them to the real `supabase.functions.invoke` and `auth.signOut`.

- [ ] **Step 3: Run it to verify it fails**

Run: `flutter test test/services/account_service_test.dart`
Expected: FAIL — `account_service.dart` not found.

- [ ] **Step 4: Implement AccountService**

```dart
// lib/services/account_service.dart
import 'package:hive/hive.dart';

import '../data/local/database.dart';
import 'analytics.dart';

/// Permanently deletes the user's account: first server-side (via the
/// `delete-account` edge function), then all local state. A failed server
/// delete throws **before** any local wipe, so local data is never lost on a
/// half-completed deletion.
class AccountService {
  AccountService({
    required Future<void> Function() deleteRemote,
    required AppDatabase db,
    required Box<String> settingsBox,
    required Analytics analytics,
    required Future<void> Function() signOut,
  })  : _deleteRemote = deleteRemote,
        _db = db,
        _settingsBox = settingsBox,
        _analytics = analytics,
        _signOut = signOut;

  final Future<void> Function() _deleteRemote;
  final AppDatabase _db;
  final Box<String> _settingsBox;
  final Analytics _analytics;
  final Future<void> Function() _signOut;

  Future<void> deleteAccount() async {
    await _deleteRemote(); // throws on failure → local data untouched
    await _db.wipe();
    await _settingsBox.clear();
    _analytics.reset();
    await _signOut();
  }
}
```

- [ ] **Step 5: Run it to verify it passes**

Run: `flutter test test/services/account_service_test.dart`
Expected: PASS.

- [ ] **Step 6: Add the provider**

In `lib/providers/providers.dart` add:

```dart
import '../services/account_service.dart';
// ...
final accountServiceProvider = Provider<AccountService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AccountService(
    deleteRemote: () async {
      final res = await client.functions.invoke('delete-account');
      if (res.status != 200) {
        throw Exception('delete-account failed (${res.status})');
      }
    },
    db: ref.watch(databaseProvider),
    settingsBox: ref.watch(settingsBoxProvider),
    analytics: ref.watch(analyticsProvider),
    signOut: () => ref.read(supabaseAuthProvider).signOut(),
  );
});
```

- [ ] **Step 7: Analyze, format, commit**

```bash
dart format .
flutter analyze
git add supabase/functions/delete-account/index.ts lib/services/account_service.dart lib/providers/providers.dart test/services/account_service_test.dart
git commit -m "feat(phase5): account deletion edge function + AccountService"
```

> **Deploy (operational, do when Supabase creds available — like Phase 4c):**
> `supabase functions deploy delete-account --project-ref <dev/qc/prod>`.
> Verify `SUPABASE_SERVICE_ROLE_KEY` is present in each project's function secrets
> (Supabase injects it by default). Record status in memory `phase4-ai-summary-deploy`-style note.

---

### Task 5: Delete-account screen + route + Settings tile

**Files:**
- Create: `lib/features/settings/delete_account_screen.dart`
- Modify: `lib/app/router.dart` (add `/settings/delete`)
- Modify: `lib/features/settings/settings_screen.dart` (add destructive tile, signed-in only)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb` (delete-flow keys, en + vi)
- Test: `test/features/delete_account_screen_test.dart`

**Interfaces:**
- Consumes: `accountServiceProvider` (Task 4), `authStateProvider`.
- Produces: ARB keys `settingsDeleteAccount`, `deleteTitle`, `deleteWarning`, `deleteConfirmWord`, `deleteConfirmHint`, `deleteButton`, `deleteError`.

- [ ] **Step 1: Add en + vi ARB keys**

`app_en.arb`:

```json
  "settingsDeleteAccount": "Delete account",
  "deleteTitle": "Delete account",
  "deleteWarning": "This permanently deletes your account and all your snapshots and projects. This cannot be undone.",
  "deleteConfirmWord": "DELETE",
  "deleteConfirmHint": "Type DELETE to confirm",
  "deleteButton": "Delete my account",
  "deleteError": "Could not delete your account. Please try again.",
```

`app_vi.arb`:

```json
  "settingsDeleteAccount": "Xoá tài khoản",
  "deleteTitle": "Xoá tài khoản",
  "deleteWarning": "Thao tác này xoá vĩnh viễn tài khoản cùng toàn bộ snapshot và project của bạn. Không thể hoàn tác.",
  "deleteConfirmWord": "DELETE",
  "deleteConfirmHint": "Nhập DELETE để xác nhận",
  "deleteButton": "Xoá tài khoản của tôi",
  "deleteError": "Không thể xoá tài khoản. Vui lòng thử lại.",
```

> `deleteConfirmWord` is `DELETE` in every locale so the typed word is locale-independent; `deleteConfirmHint` is translated.

Run: `flutter gen-l10n`

- [ ] **Step 2: Write the failing delete-screen test**

```dart
// test/features/delete_account_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/settings/delete_account_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';

void main() {
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeleteAccountScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('delete button is disabled until DELETE is typed',
      (tester) async {
    await pump(tester);
    final button = find.byKey(const Key('delete_confirm_button'));
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('delete_confirm_field')), 'nope');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(
        find.byKey(const Key('delete_confirm_field')), 'DELETE');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });
}
```

- [ ] **Step 3: Run it to verify it fails**

Run: `flutter test test/features/delete_account_screen_test.dart`
Expected: FAIL — `delete_account_screen.dart` not found.

- [ ] **Step 4: Implement DeleteAccountScreen**

```dart
// lib/features/settings/delete_account_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final confirmed = _controller.text == t.deleteConfirmWord;

    Future<void> onDelete() async {
      setState(() => _busy = true);
      try {
        await ref.read(accountServiceProvider).deleteAccount();
        // Router redirect (cleared onboarding flag + signed out) handles nav.
      } catch (_) {
        if (!mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.deleteError)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.deleteTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.deleteWarning, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            TextField(
              key: const Key('delete_confirm_field'),
              controller: _controller,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: t.deleteConfirmHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('delete_confirm_button'),
              style: FilledButton.styleFrom(backgroundColor: scheme.error),
              onPressed: (confirmed && !_busy) ? onDelete : null,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(t.deleteButton),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Add the route**

In `lib/app/router.dart`, inside the same `routes:` list where `/settings` is declared (the ShellRoute branch or top-level — match the existing pattern; `/settings` is a branch route, so add `/settings/delete` as a **top-level** `GoRoute` like `/language` to get a full-screen push):

```dart
      GoRoute(
        path: '/settings/delete',
        builder: (c, s) => const DeleteAccountScreen(),
      ),
```

Add `import '../features/settings/delete_account_screen.dart';` at the top.

- [ ] **Step 6: Add the Settings destructive tile (signed-in only)**

In `lib/features/settings/settings_screen.dart`, inside the `else ...[` block (signed-in branch), after the Sign out `ListTile`:

```dart
            const Divider(height: 0),
            ListTile(
              key: const Key('settings_delete_account'),
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                t.settingsDeleteAccount,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () => context.push('/settings/delete'),
            ),
```

- [ ] **Step 7: Run delete-screen test + settings test to verify pass**

Run: `flutter test test/features/delete_account_screen_test.dart test/features/settings_reminders_test.dart`
Expected: PASS.

- [ ] **Step 8: Format, analyze, commit**

```bash
dart format .
flutter analyze
git add lib/features/settings/delete_account_screen.dart lib/app/router.dart lib/features/settings/settings_screen.dart lib/l10n/app_en.arb lib/l10n/app_vi.arb test/features/delete_account_screen_test.dart
git commit -m "feat(phase5): delete-account screen with type-to-confirm + settings entry"
```

---

### Task 6: Data export (GDPR)

**Files:**
- Modify: `pubspec.yaml` (add `share_plus`)
- Create: `lib/services/export_service.dart`
- Modify: `lib/providers/providers.dart` (add `exportServiceProvider`)
- Modify: `lib/features/settings/settings_screen.dart` (add "Export my data" tile)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Test: `test/services/export_service_test.dart`

**Interfaces:**
- Produces:
  - `class ExportService { ExportService(AppDatabase db); Map<String, Object?> buildExport({required DateTime now}); Future<void> exportToShareSheet(); }`
  - `exportServiceProvider` → `Provider<ExportService>`
- Consumes: `getAllSnapshots()`, `getAllProjects()` (Task 3), `databaseProvider`.

- [ ] **Step 1: Add share_plus dependency**

In `pubspec.yaml`, under `dependencies:` (near `path_provider`):

```yaml
  share_plus: ^10.0.0
```

Run: `flutter pub get`
Expected: resolves successfully.

- [ ] **Step 2: Add en + vi ARB keys**

`app_en.arb`:

```json
  "settingsExportData": "Export my data",
  "exportError": "Could not export your data. Please try again.",
```

`app_vi.arb`:

```json
  "settingsExportData": "Xuất dữ liệu của tôi",
  "exportError": "Không thể xuất dữ liệu. Vui lòng thử lại.",
```

Run: `flutter gen-l10n`

- [ ] **Step 3: Write the failing export test**

```dart
// test/services/export_service_test.dart
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/services/export_service.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('buildExport has the expected shape and content', () async {
    await db.insertSnapshot(
      SnapshotsCompanion.insert(
        id: 'a', userId: 'u1', task: 'Write spec',
        progress: const Value('half'), createdAt: 1000, updatedAt: 1000,
      ),
    );
    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1', userId: 'u1', name: 'Pauz', createdAt: 1, updatedAt: 1,
      ),
    );

    final map = await ExportService(db).buildExport(now: DateTime.utc(2026, 6, 22));

    expect(map['app'], 'pauz');
    expect(map['exportedAt'], '2026-06-22T00:00:00.000Z');
    final snaps = map['snapshots'] as List;
    final projs = map['projects'] as List;
    expect(snaps, hasLength(1));
    expect((snaps.first as Map)['task'], 'Write spec');
    expect((snaps.first as Map)['progress'], 'half');
    expect(projs, hasLength(1));
    expect((projs.first as Map)['name'], 'Pauz');
  });

  test('empty DB produces empty arrays, not an error', () async {
    final map = await ExportService(db).buildExport(now: DateTime.utc(2026, 6, 22));
    expect(map['snapshots'], isEmpty);
    expect(map['projects'], isEmpty);
  });
}
```

> Note `buildExport` is `async` (it reads the DB). Adjust the signature in the interface block mentally to `Future<Map<String, Object?>> buildExport({required DateTime now})`.

- [ ] **Step 4: Run it to verify it fails**

Run: `flutter test test/services/export_service_test.dart`
Expected: FAIL — `export_service.dart` not found.

- [ ] **Step 5: Implement ExportService**

```dart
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

  String _iso(int epochMillis) =>
      DateTime.fromMillisecondsSinceEpoch(epochMillis, isUtc: true)
          .toIso8601String();
}
```

> `tags` and `links` are stored as JSON-encoded text columns (`database.dart:17-18`). Emitting them as the raw stored string is acceptable for an export; if the existing codebase has a converter that exposes them as `List<String>` on the `Snapshot` row, use that instead (check `lib/data/local/converters` / `test/data/converters_test.dart`). The test only asserts `task`/`progress`, so either is valid — match the row's actual field type.

- [ ] **Step 6: Run it to verify it passes**

Run: `flutter test test/services/export_service_test.dart`
Expected: PASS.

- [ ] **Step 7: Add the provider + Settings tile**

In `providers.dart`:

```dart
import '../services/export_service.dart';
// ...
final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ref.watch(databaseProvider)),
);
```

In `settings_screen.dart`, add a tile available to everyone (place after the analytics toggle's `Divider`, before the auth block):

```dart
          ListTile(
            key: const Key('settings_export'),
            leading: const Icon(Icons.download_outlined),
            title: Text(t.settingsExportData),
            onTap: () async {
              try {
                await ref.read(exportServiceProvider).exportToShareSheet();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(t.exportError)));
                }
              }
            },
          ),
          const Divider(height: 0),
```

- [ ] **Step 8: Run settings + export tests to verify pass**

Run: `flutter test test/services/export_service_test.dart test/features/settings_reminders_test.dart`
Expected: PASS.

- [ ] **Step 9: Format, analyze, commit**

```bash
dart format .
flutter analyze
git add pubspec.yaml pubspec.lock lib/services/export_service.dart lib/providers/providers.dart lib/features/settings/settings_screen.dart lib/l10n/app_en.arb lib/l10n/app_vi.arb test/services/export_service_test.dart
git commit -m "feat(phase5): GDPR data export to JSON via share sheet"
```

---

### Task 7: Privacy policy doc

**Files:**
- Create: `docs/core/privacy-policy.md`

- [ ] **Step 1: Author the privacy policy**

Create `docs/core/privacy-policy.md`:

```markdown
# Pauz — Privacy Policy

_Effective date: 2026-06-22_

Pauz helps you capture and resume your work context. This policy explains what
we collect, why, and the control you have over your data.

## What we collect

- **Account info (only if you sign in):** your email address and display name
  from Google or Apple Sign In. Used to sync your data across your devices.
- **Your content:** the snapshots and projects you create. Stored on your device
  and, when signed in, synced to your private account. Only you can read it
  (enforced by row-level security).
- **Anonymous usage analytics (only after you opt in):** non-identifying
  behavioural events — e.g. that a snapshot was created, with counts and flags
  but **never its contents**. Off by default; you choose during onboarding and
  can change it anytime in Settings.

## What we never collect

We never send the **contents** of your snapshots (what you are working on, your
progress, your next step, your notes, or your links) to analytics. The AI daily
summary processes your snapshot text transiently to generate the summary; it is
not stored for model training.

## Processors

- **Supabase** — authentication and encrypted data storage.
- **PostHog** — anonymous product analytics (only with your consent).
- **Anthropic (Claude)** — generates your optional AI daily summary; processes
  text transiently and does not retain it for training.

## Your rights

- **Delete your account** in Settings → Delete account. This permanently removes
  your account and all associated snapshots and projects.
- **Export your data** in Settings → Export my data (JSON of your snapshots and
  projects).
- **Withdraw analytics consent** anytime in Settings.

## Permissions

Pauz requests **notifications** (optional, for resume reminders). It does not
request camera, location, or contacts.

## Contact

Questions: support@pauz.app
```

> Adjust the support email if a canonical one exists in the repo (grep `support@`, `pauz.app`).

- [ ] **Step 2: Commit**

```bash
git add docs/core/privacy-policy.md
git commit -m "docs(phase5): author privacy policy"
```

---

### Task 8: Complete translations (zh/ja/es/he) + full verification

**Files:**
- Modify: `lib/l10n/app_zh.arb`, `lib/l10n/app_ja.arb`, `lib/l10n/app_es.arb`, `lib/l10n/app_he.arb`
- Test: full suite

**Interfaces:**
- Consumes: every new ARB key added in Tasks 2, 5, 6.

- [ ] **Step 1: Collect every new key**

The complete set added this phase: `onbConsentTitle`, `onbConsentBody`,
`onbConsentAllow`, `onbConsentDecline`, `settingsAnalytics`,
`settingsAnalyticsSubtitle`, `settingsDeleteAccount`, `deleteTitle`,
`deleteWarning`, `deleteConfirmWord`, `deleteConfirmHint`, `deleteButton`,
`deleteError`, `settingsExportData`, `exportError`.

- [ ] **Step 2: Translate into zh, ja, es, he**

Add all 15 keys to each of `app_zh.arb`, `app_ja.arb`, `app_es.arb`,
`app_he.arb` with correct translations. `deleteConfirmWord` stays `DELETE` in
every locale (the typed confirmation word is locale-independent). Match the JSON
structure and any `@key` metadata convention already used in those files.

Reference (he is RTL — Flutter handles direction; just provide the text):

| key | zh | ja | es | he |
|---|---|---|---|---|
| settingsDeleteAccount | 删除账户 | アカウントを削除 | Eliminar cuenta | מחק חשבון |
| settingsExportData | 导出我的数据 | データをエクスポート | Exportar mis datos | ייצא את הנתונים שלי |
| settingsAnalytics | 共享使用分析 | 利用状況の共有 | Compartir analíticas de uso | שתף נתוני שימוש |

(Translate the remaining keys in the same style — full sentences for
`onbConsentBody` / `deleteWarning`. Keep `deleteConfirmWord` = `DELETE`.)

- [ ] **Step 3: Generate and verify no missing translations**

Run: `flutter gen-l10n`
Expected: no "untranslated message" warnings for the new keys in any locale.

- [ ] **Step 4: Run the full test suite**

Run: `flutter test`
Expected: all pass (existing + Tasks 1-6 new tests).

- [ ] **Step 5: Analyze clean**

Run: `flutter analyze`
Expected: no issues.

- [ ] **Step 6: Format + commit**

```bash
dart format .
git add lib/l10n/app_zh.arb lib/l10n/app_ja.arb lib/l10n/app_es.arb lib/l10n/app_he.arb
git commit -m "i18n(phase5): translate compliance strings (zh/ja/es/he)"
```

---

## Final verification (before opening a PR)

- [ ] `flutter test` — all green
- [ ] `flutter analyze` — clean
- [ ] `flutter gen-l10n` — no untranslated-message warnings beyond the existing baseline
- [ ] Manual smoke (dev flavor): onboarding consent slide → Settings analytics toggle reflects it; Settings → Export my data opens share sheet with a JSON file; Settings → Delete account requires `DELETE` then (with deployed function) deletes and returns to onboarding
- [ ] Edge function `delete-account` deployed to dev/qc/prod with `SUPABASE_SERVICE_ROLE_KEY` available (operational; mirror Phase 4c)
- [ ] Open PR `feature/phase-5-compliance` → `develop`

## Out of scope (operational — not this plan)

- App Store screenshots, App Privacy nutrition label, TestFlight, store submission
- Hosting the privacy policy at `pauz.app/privacy`
- Monetization (RevenueCat)
