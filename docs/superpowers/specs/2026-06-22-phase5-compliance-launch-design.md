# Phase 5 — Compliance & Launch (compliance code) — Design

> Maps to **Week 5** of `docs/core/08-build-plan.md` and the requirements in
> `docs/core/14-compliance-privacy.md`. Phase 4 (AI summary, analytics,
> onboarding, i18n, polish) is complete. Phase 5 delivers the **App Store /
> GDPR compliance blockers** that a coding agent can build:
>
> 1. **Account deletion** — Apple *requires* in-app account deletion for any app
>    with sign-in. This is the hard launch blocker.
> 2. **Data export** — GDPR right to data portability.
> 3. **Analytics consent gate** — GDPR opt-in before any behavioural analytics.
> 4. **Privacy policy** — authored as a doc (hosting is operational).
>
> **Out of scope (operational, not coding):** App Store screenshots, App Privacy
> nutrition label, TestFlight beta, store submission, monetization. CI/CD already
> exists (`.github/workflows/ci.yml` + `release.yml`).

## Decisions locked during brainstorming

| Topic | Decision |
|---|---|
| Phase 5 scope | **Compliance code only**: account deletion + data export + analytics consent gate + privacy-policy doc. Store/ops tasks excluded. |
| Analytics consent | **Opt-in**. Analytics **OFF by default**; a consent slide in onboarding asks the user. A Settings toggle changes it anytime. |
| Delete confirmation | **Type-to-confirm** — user types `DELETE` before the destructive button enables. |
| Export delivery | **Native share sheet** (`share_plus`) — write JSON to a temp file, open the OS share sheet. |
| Localization | **All 6 languages** (en, vi, zh, ja, es, he), matching Phase 4. en + vi authored; zh/ja/es/he translated. |

Build order: **5c (consent) → 5a (deletion) → 5b (export) → 5d (privacy doc)**.
5c is wired first because the consent-aware `analyticsProvider` is a small,
foundational change other sub-phases reference. Each sub-phase gets its own
commit, matching the Phase 3/4 workflow.

---

## 5a — Account deletion *(Apple-required blocker)*

### Edge function — `supabase/functions/delete-account/index.ts`

Mirrors the established `ai-summary` function (CORS preamble, JWT verification,
JSON helper).

1. Handle `OPTIONS` (CORS). Reject non-`POST`.
2. Read `Authorization` header; reject `401` if missing.
3. Create an **anon** client with the caller's JWT to resolve the authenticated
   user: `supabase.auth.getUser()` → `user.id`. Reject `401` if unresolved.
4. Create a **service-role** client from `SUPABASE_URL` +
   `SUPABASE_SERVICE_ROLE_KEY` (Supabase secrets, never client-exposed) and call
   `admin.auth.admin.deleteUser(user.id)`.
5. The `snapshots` and `projects` tables reference `auth.users(id)` with
   `on delete cascade` (per `docs/core/03-data-model.md`), so deleting the auth
   user removes all their rows server-side. No manual row deletion needed.
6. Return `{ ok: true }` on success; `500` with a clear message on failure.

> **Secret dependency:** `SUPABASE_SERVICE_ROLE_KEY` must be set in the function's
> secrets for each env (dev/qc/prod). Supabase injects `SUPABASE_URL` and
> `SUPABASE_SERVICE_ROLE_KEY` into edge functions by default, but the plan's
> deploy step verifies this. Deploy to dev/qc/prod alongside `ai-summary`.

### Client — `lib/services/account_service.dart`

`AccountService` with `Future<void> deleteAccount()`:

1. `supabase.functions.invoke('delete-account')`. Throw on non-success so the UI
   can surface an error and **not** wipe local data on a failed server delete.
2. On success, in order:
   - `database.wipe()` — new method clearing `snapshots`, `syncQueue`, `projects`.
   - `settingsBox.clear()` — drops onboarding flag, locale, consent, reminders.
   - `analytics.reset()` — clears the PostHog identity.
   - `supabaseAuth.signOut()` — clears the session; the router redirect then
     routes to `/onboarding` (onboarding flag was just cleared).

`AppDatabase.wipe()` (in `lib/data/local/database.dart`): a single transaction
that runs `delete(snapshots)`, `delete(syncQueue)`, `delete(projects)`.

`accountServiceProvider` in `providers.dart`, wiring `supabaseClientProvider`,
`databaseProvider`, `settingsBoxProvider`, `analyticsProvider`,
`supabaseAuthProvider`.

### UI — `lib/features/settings/delete_account_screen.dart`

- Settings gains a destructive **"Delete account"** `ListTile` (error color,
  `Icons.delete_forever_outlined`), shown **only when signed in**, below Sign out.
- Route `/settings/delete` → `DeleteAccountScreen`:
  - Explains the action is **permanent** and lists what is deleted.
  - A `TextField` requiring the literal word `DELETE` (case-sensitive, matches the
    ARB-provided confirmation word). The destructive `FilledButton` is disabled
    until the input matches.
  - On confirm: show a blocking progress indicator, call
    `accountService.deleteAccount()`. On success the router redirect handles
    navigation. On error, show a `SnackBar` and re-enable the button (local data
    untouched).

---

## 5b — Data export (GDPR)

### Service — `lib/services/export_service.dart`

`ExportService.exportToShareSheet()`:

1. Read all snapshots and projects from **Drift** (local DB is the offline-safe
   source of truth and already mirrors the cloud via sync). Reuse existing
   `AppDatabase` queries (`watchAll` has a one-shot sibling, or add
   `getAllSnapshots()` / `getAllProjects()` one-shot reads).
2. Build a JSON map:
   ```json
   {
     "app": "pauz",
     "exportedAt": "<ISO-8601 UTC>",
     "snapshots": [ { full row fields } ],
     "projects": [ { full row fields } ]
   }
   ```
   Serialize each row's fields explicitly (no internal Drift companion types).
   Dates as ISO-8601 strings.
3. Write to `${getTemporaryDirectory()}/pauz-export-<YYYY-MM-DD>.json`
   (`path_provider`, already a dependency).
4. `Share.shareXFiles([XFile(path)], ...)` (`share_plus`, **new dependency**).

`exportServiceProvider` in `providers.dart`.

### UI

Settings gains an **"Export my data"** `ListTile` (`Icons.download_outlined`),
available to **everyone** (data lives locally; sign-in not required). On tap:
call `exportService.exportToShareSheet()`; show a `SnackBar` on error.

### Dependency

Add `share_plus: ^10.0.0` to `pubspec.yaml`.

---

## 5c — Analytics consent gate *(foundation — build first)*

### Service — `lib/services/consent_service.dart`

`ConsentService` over the shared `settings` Hive box:
- key `analytics_consent`; `bool isGranted()` → `_box.get(key) == 'true'`
  (**default false**); `Future<void> set(bool)`.

### Provider changes — `providers.dart`

- `analyticsConsentProvider` — a `Notifier<bool>` reading/writing
  `ConsentService`, so UI rebuilds on change.
- `analyticsProvider` becomes consent-aware:
  ```
  final hasKey = env.posthogApiKey.isNotEmpty;
  final consent = ref.watch(analyticsConsentProvider);
  return (hasKey && consent) ? PostHogAnalytics() : NoopAnalytics();
  ```
  Because `analyticsProvider` now `watch`es consent, flipping consent rebuilds it
  and every emit point picks up the new instance automatically.
- When consent flips, the notifier also calls `Posthog().enable()` /
  `Posthog().disable()` (guarded by `hasKey`) so the SDK stops/starts capturing.
  On disable, also `Posthog().reset()` to clear any anonymous id.

> **Note on bootstrap:** PostHog is still `setup()` in `bootstrap.dart` when a key
> exists (unchanged), but with consent default false the app emits nothing until
> the user opts in. No PII is captured before consent.

### Onboarding — consent slide

`lib/features/onboarding/onboarding_screen.dart`:
- Insert a **consent slide** after the value/how/resume slides and **before** the
  notification pre-permission step. Copy: "Help improve Pauz" + a one-line,
  no-PII explanation; **Allow** and **No thanks** buttons that set consent then
  advance. (The existing per-page Next button is replaced on this page by the two
  choice buttons, like the notification page already does.)
- `_lastIndex` 3 → 4; `_Dots` count updates accordingly.
- Skip (`onb_skip`) leaves consent at its default (false).

### Settings — toggle

A **"Share usage analytics"** `SwitchListTile` (`Icons.insights_outlined`) bound
to `analyticsConsentProvider`, with a subtitle explaining it's anonymous and
never includes snapshot content.

---

## 5d — Privacy policy doc

Author `docs/core/privacy-policy.md` (English), covering:
- **What we collect:** email/name from Google/Apple OAuth (only if signed in);
  anonymous behavioural analytics events (only after consent).
- **What we never collect:** snapshot content (task / progress / next step / notes)
  is never sent to analytics.
- **Why & legal basis:** sync, product improvement.
- **Your rights:** in-app account deletion, in-app data export, withdraw analytics
  consent anytime.
- **Storage & processors:** Supabase (data), PostHog (analytics), Anthropic
  (AI summary — processes snapshot text transiently, not stored for training).
- **Contact** + effective date.

Hosting at `pauz.app/privacy` and the App Store privacy label remain operational.

---

## i18n

All new user-facing strings go to ARB. New keys (illustrative names):

- `settingsDeleteAccount`, `settingsExportData`, `settingsAnalytics`,
  `settingsAnalyticsSubtitle`
- `deleteTitle`, `deleteWarning`, `deleteConfirmWord` (value `DELETE` — same in
  all locales so the typed word is locale-independent), `deleteConfirmHint`,
  `deleteButton`, `deleteError`
- `exportError`, `exportEmpty` (optional)
- `onbConsentTitle`, `onbConsentBody`, `onbConsentAllow`, `onbConsentDecline`

en + vi authored; zh/ja/es/he translated for every new key (no missing keys —
`flutter gen-l10n` must pass with no untranslated-message warnings beyond the
existing baseline).

---

## Tests

- **`account_service_test.dart`** — with fake Supabase/db/box/analytics/auth:
  asserts deletion order (invoke → wipe → clear → reset → signOut) and that a
  **failed invoke does NOT wipe local data**.
- **`export_service_test.dart`** — JSON shape: top-level keys, snapshot/project
  field coverage, ISO date format; empty-DB produces empty arrays not an error.
- **`consent_gate_test.dart`** — `analyticsProvider` returns `NoopAnalytics` when
  consent false (even with a key) and `PostHogAnalytics` when key + consent true.
- **Onboarding widget test** — consent slide appears; Allow sets consent true,
  No thanks leaves it false; flow still completes.
- **Delete screen widget test** — destructive button disabled until `DELETE`
  typed; enabled on exact match.

---

## Files touched (summary)

**New**
- `supabase/functions/delete-account/index.ts`
- `lib/services/account_service.dart`
- `lib/services/consent_service.dart`
- `lib/services/export_service.dart`
- `lib/features/settings/delete_account_screen.dart`
- `docs/core/privacy-policy.md`
- `test/account_service_test.dart`, `test/export_service_test.dart`,
  `test/consent_gate_test.dart`, plus onboarding/delete widget tests

**Modified**
- `lib/data/local/database.dart` (`wipe()`, one-shot `getAll*` reads)
- `lib/providers/providers.dart` (consent + analytics + account + export providers)
- `lib/features/settings/settings_screen.dart` (3 new tiles)
- `lib/features/onboarding/onboarding_screen.dart` (consent slide)
- `lib/app/router.dart` (`/settings/delete` route)
- `lib/l10n/app_*.arb` (6 files)
- `pubspec.yaml` (`share_plus`)

## Non-goals (Phase 5)

- App Store screenshots, App Privacy nutrition label, TestFlight, store
  submission — operational.
- Privacy-policy **hosting** — operational (doc authored here).
- Monetization (RevenueCat) — see `docs/core/07-monetization.md`, post-MVP.
- Android Glance widget — post-MVP (`docs/core/10-roadmap.md`).
