# 02 — Technical Decisions

## Stack

| Decision | Choice | Reason | Trade-off |
|---|---|---|---|
| Framework | **Flutter** | 1 codebase iOS + Android, near-native performance, hot reload, good UI control | No built-in OTA (needs Shorebird for hotfixes) |
| Backend | **Supabase** | Postgres + RLS + Auth + Edge Functions, generous free tier, official `supabase_flutter` | Slight vendor lock-in |
| **Auth** | **Google + Apple OAuth** | 1-tap login, no password management; Supabase supports both out of the box | Needs OAuth credentials config per env |
| **Multilingual** | **Flutter gen-l10n (intl + ARB)** | Official standard, type-safe, separates strings to ARB from day 1 | Requires discipline to not hardcode strings |
| **Environments** | **3 flavors: dev / qc / prod** | Separates data + config by env, safe testing before prod | Slightly complex initial setup |
| Local storage | **Drift (SQLite) + Hive** | Drift for reactive offline-first queries; Hive for key-value (settings, locale, cache) | Drift has a slight learning curve (code-gen) |
| Sync strategy | **Local-first, background sync** | Snapshots must be saved instantly even offline | Requires building a custom sync layer |
| State | **Riverpod** | Modern standard — handles UI state & async cache, easily testable | Need to get used to the provider pattern |
| Networking | **supabase_flutter + dio** | supabase_flutter for CRUD/auth; dio for edge functions | — |
| Navigation | **go_router** | Declarative, built-in deep linking for widget taps (`pauz://`) | — |
| Widget | **home_widget + native (WidgetKit/Glance)** | `home_widget` bridges data Flutter→native; still need Swift + Kotlin for widget UI | Touching native code on 2 platforms |
| AI summary | **Claude API via Edge Function** | Doesn't expose API key client-side; free for MVP | Requires 1 extra edge function |
| Push/reminder | **flutter_local_notifications** | Scheduled local notifications — sufficient, no need for FCM server | — |
| ~~Payments~~ | **Postponed (post-MVP)** | Completely free MVP to focus on product validation. See `07-monetization.md` for future plans | — |

## Why local-first is the most important decision

This app provides value exactly at the *moment of interruption* — and that moment might lack network connection (commuting, in an elevator, weak signal). If snapshots rely on the network, the app will fail when needed most. Therefore:

1. Every write goes to Drift (local) first, UI updates instantly via reactive streams
2. Sync engine pushes to Supabase in the background when online (`connectivity_plus` detects it)
3. Conflicts are rare (1 user, low concurrency) → last-write-wins based on `updated_at`

## Three new decisions (MVP scope)

- **Completely free**: no paywalls, no snapshot limits. The MVP goal is to validate if users form a habit — monetization only makes sense after proving retention.
- **Auth only Google + Apple**: dropped magic links to reduce friction. 2 buttons, 1 tap, done. Apple Sign In is mandatory for the App Store if Google is present.
- **i18n + flavors from day 1**: these two are extremely hard to retrofit later. Doing it right initially is much cheaper.

## Architecture

```
┌─────────────────────────────────────────────┐
│                   Flutter                     │
│   (flavor: dev / qc / prod — env config)      │
│  ┌────────────┐  ┌──────────┐  ┌──────────┐  │
│  │  Screens   │  │ Riverpod │  │ Native   │  │
│  │ (go_router)│◄─┤providers │  │ Widgets  │  │
│  │  + l10n    │  └────┬─────┘  │ (Widget  │  │
│  └────────────┘       │        │  Kit/    │  │
│         ▲             ▼        │  Glance) │  │
│         │      ┌──────────────┐└────┬─────┘  │
│         │      │ Repository + │     │        │
│         │      │ Sync engine  │     │home_   │
│  ┌──────┴──────┐      │             │widget  │
│  │ Drift SQLite │◄────┘             │        │
│  │  + Hive      │◄──────────────────┘        │
│  └─────────────┘                             │
└────────────────────┬─────────────────────────┘
                     │ HTTPS (background)
                     ▼
┌─────────────────────────────────────────────┐
│   Supabase (dev+qc share 1, prod separate)    │
│  Postgres + RLS │ OAuth (Google/Apple)        │
│                 │ Edge Functions → ai-summary  │
└─────────────────────────────────────────────┘
```
