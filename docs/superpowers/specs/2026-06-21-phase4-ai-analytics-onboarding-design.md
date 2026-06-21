# Phase 4 — AI · Analytics · Onboarding · i18n · Polish (Master Design)

> Maps to **Week 4** of `docs/core/08-build-plan.md`. Phase 3 (reminders, stats v2,
> links, projects, iOS widget) is complete. Phase 4 closes the MVP feature set:
> measurable retention, first-run experience, AI value-add, full localization, and
> store-ready polish.

This is a **master spec** covering six independent sub-phases. Each sub-phase gets
its own implementation plan and commit, matching the Phase 3 workflow. Build order:

**4a → 4b → 4d → 4e → 4f**, with **4c** (live edge-function deploy) slotted in when
Supabase + Claude credentials are available.

## Decisions locked during brainstorming

| Topic | Decision |
|---|---|
| Analytics keys | Read from `Env` / `--dart-define`; **graceful no-op** when a key is empty. Real keys added later with no code change. |
| AI summary | Build **and deploy live** to Supabase; Claude key set in Supabase secrets during the 4c session. |
| Localization | **All 6 languages now**: en, vi, zh, ja, es, he (he = RTL). |
| Onboarding copy | Drafted from branding (`Pause the chaos. Resume with clarity.`), en + vi + 4 others. |

---

## 4a — Analytics & Monitoring *(foundation — build first)*

**Why first:** `docs/core/13-analytics-monitoring.md` calls this the #1 gap — without
it, D1/D7/D30 retention cannot be measured and the "pivot if D7 < 30%" rule from
`09-risks.md` is unenforceable. Later sub-phases (4b, 4d) emit events into it.

### Components
- **`lib/services/analytics.dart`**
  - `abstract class Analytics` with `track(String event, [Map<String,Object?> props])`,
    `setUser(String? id)`, `reset()`.
  - `PostHogAnalytics implements Analytics` — wraps `posthog_flutter`.
  - `NoopAnalytics implements Analytics` — all methods no-op.
  - `AnalyticsEvent` — string constants for the 8 events (single source of truth).
- **`analyticsProvider`** (in `providers.dart`): returns `PostHogAnalytics` when
  `Env.posthogApiKey` is non-empty, else `NoopAnalytics`.
- **Sentry**: initialized in `bootstrap.dart`. Only when `Env.sentryDsn` is non-empty
  do we wrap `runApp` inside `SentryFlutter.init(..., appRunner: ...)`. Tags:
  `flavor`, `locale`. `tracesSampleRate = Env.isProd ? 0.2 : 1.0`. When DSN empty,
  `runApp` is called directly (no Sentry overhead in dev).
- **`Env`** gains `posthogApiKey`, `posthogHost` (default `https://us.i.posthog.com`),
  `sentryDsn`, and an `isProd` getter. Values via `String.fromEnvironment` per flavor.
  `env/dev.json`, `env/qc.json`, `env/prod.json`, `env/example.json` gain the three
  keys, **empty strings for now**.

### The 8 events and emit points
| Event | Emit point | Props (no PII) |
|---|---|---|
| `app_opened` | lifecycle `resumed` (reuse existing observer in `providers.dart`) | — |
| `snapshot_created` | snapshot create flow | `has_tag`, `has_project`, `link_count` |
| `snapshot_resumed` | resume action (detail screen / widget deep link) | `source` (`app`/`widget`) |
| `reminder_received` | `reminder_notifier` when a notification is shown | — |
| `reminder_tapped` | notification tap handler | — |
| `widget_tapped` | widget deep-link handler | — |
| `onboarding_completed` | end of onboarding (4b) | — |
| `language_changed` | `LocaleNotifier.setLocale` (4d) | `locale` |

> **Privacy:** never send snapshot text (task/progress/next_step). Only behavioural
> events with non-identifying counts/flags. Matches doc 13.

### Init wiring
`bootstrap.dart`: open Hive → init Supabase → (optionally) init PostHog →
init analytics provider override → run inside Sentry zone if DSN present.

---

## 4b — Onboarding

### Components
- **`lib/features/onboarding/onboarding_screen.dart`** — `PageView` of 3 slides:
  1. **Value prop** — "Pause the chaos. Resume with clarity." + one-line problem framing.
  2. **How it works** — the 3-field snapshot (doing / progress / next step) in 30s.
  3. **Resume anywhere** — widget + sub-5s resume.
  Then a **notification pre-permission slide** explaining why reminders help, with
  "Enable reminders" (triggers `reminder_service` OS permission request) and "Maybe later".
  Final CTA "Get started" → marks done → routes onward.
- **Gating**: `onboarding_done` bool flag in the settings Hive box. A `GoRouter`
  redirect sends users without the flag to `/onboarding`.
- Emits `onboarding_completed`. All copy in ARB (en + vi authored; zh/ja/es/he in 4d).

---

## 4c — AI daily summary *(deploy live)*

### Edge function — `supabase/functions/ai-summary/index.ts`
1. Verify JWT → `user_id`.
2. Fetch today's snapshots for that user (server-side, RLS-safe).
3. Call **Claude API** (`claude-haiku-4-5` for cost) with a **locale-aware** prompt;
   key from Supabase secrets (`ANTHROPIC_API_KEY`), never exposed to client.
4. Return `{ summary, focusTime, interruptCount }`.
5. Enforce **1 summary / user / day** server-side (cheap guard); empty-day returns a
   friendly empty result, not an error.

### Client
- **`lib/services/ai_summary_service.dart`** — `supabase.functions.invoke('ai-summary',
  body: {date, locale})`. **Hive cache** in box `ai_summary`, keyed by `date+locale`;
  no re-call within the same day.
- **Stats screen** gains a summary card with loading / empty / error states. Feature
  degrades gracefully if the function is unreachable (card hidden or shows retry).

---

## 4d — Language picker (all 6 languages)

### Components
- New ARB files: `app_zh.arb`, `app_ja.arb`, `app_es.arb`, `app_he.arb` — full
  translations of every key in `app_en.arb`.
- **Language picker** in Settings: a tile → screen/dialog listing the 6 languages by
  **native name** with a checkmark on the current one. Selection calls
  `localeProvider.setLocale(code)` (already persists to Hive) + emits `language_changed`.
- **RTL**: audit widgets for hardcoded `EdgeInsets.only(left/right:)` and
  `Alignment.centerLeft/Right`; convert to `EdgeInsetsDirectional` /
  `AlignmentDirectional`. Flutter applies `he` directionality automatically via
  `MaterialApp.locale`.

---

## 4e — Icons & splash

- **`flutter_launcher_icons`** + **`flutter_native_splash`** configured **per flavor**
  (source art from `design/icons/master`). Generates iOS + Android assets.
- **Flavor banner**: a visible dev/qc corner banner using `Env.bannerColor`
  (`Env.showBanner` already distinguishes prod). Implemented as an overlay `Banner`
  wrapping the app, shown only when `flavor != prod`.

---

## 4f — Tests *(reduced scope)*

Already present: `sync_engine_*_test.dart`, `today_stats_test.dart`,
`snapshot_form_test.dart`. Remaining work:
- **RTL golden test** rendering a key screen under `he` (catches directional layout regressions).
- Coverage for new 4a–4d code: `Analytics` no-op selection, onboarding gating/redirect,
  `ai_summary_service` cache behaviour (with a fake function client), language-picker
  selection + `language_changed` emission.

---

## Non-goals (Phase 4)

- Android Glance widget (post-MVP, doc 10).
- Real PostHog/Sentry/Claude dashboards or account provisioning (keys wired, accounts
  out of scope).
- Monetization, account deletion, data export, CI/CD — these are **Week 5** (Phase 5).
