# Pauz — Focus & Resume

[![CI](https://github.com/sonhvse61570/pauz/actions/workflows/ci.yml/badge.svg)](https://github.com/sonhvse61570/pauz/actions/workflows/ci.yml)
[![Release](https://github.com/sonhvse61570/pauz/actions/workflows/release.yml/badge.svg)](https://github.com/sonhvse61570/pauz/actions/workflows/release.yml)

> Pause the chaos. Resume with clarity.
> An app that helps you "package" your work context in 30 seconds when interrupted, and resume in under 5 seconds.

## Overview
- **One-liner**: Pause & resume deep work — save your context when interrupted and instantly regain your workflow.
- **Target user**: Deep knowledge workers (developers, designers, writers, researchers).
- **Core value**: Reduce cognitive load when resuming work, and make true deep work time visible.
- **Platform**: iOS and Android (home-screen widget on both).

## Tech Stack
- **Framework**: Flutter
- **Backend & Auth**: Supabase (Postgres + RLS + Auth + Edge Functions) + Google & Apple Sign In
- **State Management**: Riverpod
- **Local Database**: Drift (SQLite) + Hive (for settings/cache)
- **Routing**: `go_router`
- **Sync**: local-first with watermark-based background sync (last-write-wins)
- **AI**: Claude (Anthropic) daily summary via a Supabase Edge Function (key server-side only)
- **Analytics & Monitoring**: PostHog (opt-in consent) + Sentry, both no-op until keys configured
- **Multilingual**: `intl` (en, vi, zh, ja, es, he, ko — incl. RTL)
- **Environments**: 3 flavors (dev, qc, prod)

## Current Status

Latest release: **[v1.5.0](https://github.com/sonhvse61570/pauz/releases/tag/v1.5.0)**.

- **Phase 1 — Offline Core Loop** ✅ Create / View / Confirm snapshots, timeline, stats, local-first Drift storage, flavors, i18n, tests.
- **Phase 2 — Cloud, Auth & Sync** ✅ Supabase backend (profiles/projects/snapshots + RLS), anonymous-first identity, Google sign-in, device→account re-stamp, push/pull sync.
- **Phase 3 — Reminders, Stats, Links, Projects & Widget** ✅ Interrupt reminders (Settings toggle, daily cap), Stats v2 (Today/Week/All + tag chart), snapshot links (capture + open), Projects (local table + CRUD + cross-device sync), iOS lock-screen/home widget.
- **Phase 4 — AI, Analytics, Onboarding & i18n** ✅ Claude AI daily summary (Edge Function), PostHog + Sentry wiring, 3-slide onboarding, all 6 languages incl. RTL, icons/splash, polish.
- **Phase 5 — Compliance & Launch** ✅ In-app account deletion (Apple-required; `delete-account` Edge Function + type-to-confirm), GDPR data export (JSON via share sheet), opt-in analytics consent gate, privacy policy.
- **Phase 6 — Android Widget** ✅ Jetpack Glance home-screen widget showing the latest active snapshot (task + next step), tap-to-resume deep link, reusing the cross-platform widget layer — Android reaches iOS widget parity.

See design specs + plans in [docs/superpowers](docs/superpowers). Full feature & setup docs live in the [project Wiki](https://github.com/sonhvse61570/pauz/wiki).

## Getting Started

1. Set up Flutter (FVM recommended — the version is pinned in `.fvmrc`).
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Create your local env files from the template (these are git-ignored):
   ```bash
   cp env/example.json env/dev.json   # then fill in the Supabase values
   ```
   `env/dev.json` / `env/qc.json` use the `*_SHARED` keys; `env/prod.json` uses the `*_PROD` keys.
4. Generated sources (Drift) are committed, so codegen is optional. Regenerate only after schema changes:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
5. Run the app (the env file is required — it supplies the Supabase URL/key):
   ```bash
   flutter run -t lib/main_dev.dart --flavor dev --dart-define-from-file=env/dev.json
   ```

### Flavors

| Flavor | Entrypoint | Env file |
|--------|------------|----------|
| dev | `lib/main_dev.dart` | `env/dev.json` |
| qc | `lib/main_qc.dart` | `env/qc.json` |
| prod | `lib/main_prod.dart` | `env/prod.json` |

## Quality & Releases

- **CI** (`.github/workflows/ci.yml`) runs `dart format`, `flutter analyze`, `flutter test`, and a debug **Android build** on every PR and push to `main`/`develop` — the Android build catches gradle/AGP/desugaring breaks before release.
- **Releases** (`.github/workflows/release.yml`) are tag-driven: pushing a `vX.Y.Z` tag builds the production Android APK + AAB, uploads the AAB to the Google Play **internal** track (when signing + Play are configured), and publishes a GitHub Release with an auto-generated changelog.

```bash
# cut a release from main (after the release PR is merged)
git tag vX.Y.Z && git push origin vX.Y.Z
```

### Distribution (Fastlane)

| Channel | Workflow | Fastlane | Status |
|---------|----------|----------|--------|
| Firebase App Distribution (QC) | `distribute.yml` (manual) | `android distribute_qc` | ✅ live |
| Google Play internal | `release.yml` (tag `v*`) | `android play_internal` | 🟡 needs one-time Play Console setup |
| Google Play production (draft) | `promote.yml` (manual) | `android promote_production` | 🟡 after internal |
| iOS TestFlight / App Store | `ios-release.yml` (manual) | `ios beta` / `ios release` | 🟡 scaffolded, gated on Apple account |

Runbooks: [android/fastlane/README.md](android/fastlane/README.md) · [ios/fastlane/README.md](ios/fastlane/README.md).
Local secret files (keystores, service accounts, `.env`) can be backed up to one
base64 blob with [scripts/secrets.sh](scripts/secrets.sh) (`encode` / `decode`).

## Contributing

This repo follows the **Gitflow** model (`develop` is the default branch; releases flow `develop → release/* → main`). `main` and `develop` are protected — work happens on `feature/*` branches via pull requests. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Documentation
Product decisions, user flow, data model, and roadmap live in [docs/core](docs/core); design specs in [docs/superpowers/specs](docs/superpowers/specs).
