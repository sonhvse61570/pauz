# 08 — Build Plan (4 weeks)

> MVP scope: **completely free**, no charges. Focus on validating user habits.
>
> ⏱️ **Timeline note**: with 6 languages + RTL + analytics + compliance, the scope is larger than the initial 4 weeks. The plan is now **5 weeks**. If you want to cut it to 4 weeks: launch only en+vi, postpone analytics until after launch (but DO NOT postpone account deletion — Apple requires it).

## Principles

- **Week 1 completely offline**: core loop does not depend on any service. If after week 1 you don't want to use your own app → adjust it first.
- **i18n + flavors from day 1**: these two are the most time-consuming to retrofit. Do it right from the beginning.
- **Widgets in week 3**: need the core loop stabilized before touching the most complex part.

---

## Week 1 — Core loop + foundation (offline only)

**Milestone**: create + view + resume snapshot works offline, dev flavor runs, i18n framework is ready.

| Day | Task |
|---|---|
| 1 | Setup Flutter; **3 flavors (dev/qc/prod)** + `Env` config + entry points; go_router; theme |
| 2 | **i18n setup** (gen-l10n, app_en.arb + app_vi.arb); Drift schema + code-gen; basic Riverpod |
| 3 | `snapshot_create_screen`: 3 fields, 30s timer, tag picker (strings from ARB) |
| 4 | Home screen: stat cards, recent list, CTA |
| 5 | Confirm + Snapshot Detail/Resume screen, `resumed_at` tracking |
| 6 | Timeline screen: group by date, filter tag |
| 7 | Polish, local test (dev flavor), ensure no hardcoded strings |

---

## Week 2 — Cloud & auth (Google + Apple)

**Milestone**: Google/Apple login works, multi-device data sync, all 3 envs are functional.

| Day | Task |
|---|---|
| 8 | Supabase: local stack for dev + 2 hosted projects (qc/prod); schema, RLS, auto-profile trigger |
| 9 | **Google Sign In** via `supabase.auth.signInWithOAuth`; config OAuth clients for flavors |
| 10 | **Apple Sign In**; deep link `pauz://login-callback`; 2-button auth UI |
| 11 | `SyncEngine`: sync_queue, flush when online, optimistic update |
| 12 | `SnapshotRepository` connecting Drift ↔ Supabase, last-write-wins |
| 13 | Test offline → online, multi-device sync |
| 14 | Test auth + sync on dev/qc/prod, verify env isolation |

---

## Week 3 — Widget & polish

**Milestone**: lock screen widget can resume, reminders work.

| Day | Task |
|---|---|
| 15 | `home_widget`, `widget_bridge.dart`, passing data to native |
| 16 | iOS WidgetKit: Widget Extension, read App Group, render `task` + `next_step` |
| 17 | iOS deep link `pauz://snapshot/:id`, test widget → app end-to-end |
| 18 | Stats screen: focus time, interrupt count, distribution by tag |
| 19 | `ReminderService`: lifecycle observer + flutter_local_notifications, max 2/day |
| 20 | Attached links, Projects management, **review all strings to ARB** |
| 21 | Polish: animation, loading/empty/error states |

---

## Week 4 — AI + analytics

**Milestone**: AI summary runs, analytics + crash reporting work, retention can be measured.

| Day | Task |
|---|---|
| 22 | Edge Function `ai-summary` + Claude API (free), Hive cache, pass locale |
| 23 | **Language picker**; finalize en + vi translation; runtime test; **RTL test with `he`** |
| 24 | **PostHog**: track 8 core events; **Sentry**: crash reporting by env |
| 25 | 3-screen Onboarding + pre-permission screen (notification) |
| 26 | App icons + splash for 3 flavors; dev/qc environment banners |
| 27 | Unit test SyncEngine + TodayStats; widget test SnapshotForm |
| 28 | RTL Golden test; bug fixes; review all strings added to ARB |

---

## Week 5 — Compliance & launch (pre-launch hardening)

**Milestone**: pass App Store review, launch.

| Day | Task |
|---|---|
| 29 | **Account deletion** (Apple requirement): edge function + Settings UI |
| 30 | **Data export** (GDPR) + Privacy policy hosted at `pauz.app/privacy` |
| 31 | App Privacy nutrition label; analytics consent (cookieless GDPR) |
| 32 | CI/CD GitHub Actions (auto qc build) or Codemagic |
| 33 | TestFlight beta (qc flavor), send to 5–10 real users, collect feedback |
| 34 | Fix bugs from feedback; App Store screenshots (en + vi); bilingual description |
| 35 | Build prod flavor, submit for review; prep Show HN + Product Hunt |

> Translations for `zh / ja / es / he` can be done in parallel or the week after launch (only fill ARB, don't touch code).

---

## pubspec.yaml — main packages

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:        # i18n
    sdk: flutter
  intl: any

  # Navigation
  go_router: ^13.0.0

  # State
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0

  # Local DB + cache
  drift: ^2.18.0
  sqlite3_flutter_libs: ^0.5.0
  hive_flutter: ^1.1.0

  # Remote + auth
  supabase_flutter: ^2.5.0      # Google + Apple OAuth built-in
  dio: ^5.4.0

  # Widget bridge
  home_widget: ^0.5.0

  # Notifications
  flutter_local_notifications: ^17.0.0

  # Analytics + monitoring
  posthog_flutter: ^4.0.0
  sentry_flutter: ^8.0.0

  # Utils
  connectivity_plus: ^6.0.0
  uuid: ^4.4.0
  flutter_launcher_icons: ^0.13.0   # flavor icons
  flutter_native_splash: ^2.4.0

dev_dependencies:
  drift_dev: ^2.18.0
  build_runner: ^2.4.0
  riverpod_generator: ^2.3.0
  flutter_flavorizr: ^2.2.0     # generate native flavor config

flutter:
  generate: true                # enable gen-l10n
```

> **Removed** `purchases_flutter` (RevenueCat) from MVP. Add it back when monetization is enabled — see `07-monetization.md`.
