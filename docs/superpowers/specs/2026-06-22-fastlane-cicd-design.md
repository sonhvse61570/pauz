# Fastlane + Store Deployment CI/CD Design

**Date:** 2026-06-22
**Status:** Approved
**Scope:** Introduce Fastlane as the build+deploy engine for the Pauz Flutter app and wire it into the existing GitHub Actions pipeline. Adds automated Google Play deployment (internal track) and moves Firebase App Distribution under Fastlane. Android-only implementation; iOS lanes are scaffolded as placeholders for a later phase.

## Goal

Turn the current raw-action automation into a Fastlane-driven pipeline where:

- Fastlane lanes own `flutter build` → signing → store upload, so the exact same deploy is reproducible locally (`bundle exec fastlane android <lane>`) and in CI.
- Tagging a release (`vX.Y.Z`) builds the production AAB and uploads it to the Google Play **internal** track. Promotion to production stays manual.
- Manual QC distribution ships the QC APK to Firebase App Distribution through Fastlane (replacing the `wzieba` marketplace action).
- GitHub Actions remains the thin orchestration layer: checkout, tool setup, secret materialization, then call a lane.

This builds directly on the existing CI + Release design (`2026-06-21-release-workflow-design.md`) — that design's signing, secrets, and triggers are preserved; this one swaps the build/deploy bodies to Fastlane and adds Play upload.

## Decisions (locked)

- **Platform scope:** Android implemented now. iOS Fastlane structure scaffolded (`ios/fastlane/`) but lanes are stubs that error if invoked.
- **Play deploy flow:** tag `v*.*.*` → upload to `internal` track with `release_status: completed`. Promotion internal → production is a separate manual dispatch lane that lands a **draft** production release (human clicks "release" in Play Console).
- **Fastlane depth:** Fastlane is the build+deploy engine (Approach A). `distribute.yml` and `release.yml` are refactored to call lanes; `ci.yml` is unchanged.
- **GitHub Release kept:** `release.yml` still publishes a GitHub Release with the AAB/APK attached, alongside the Play upload, as an artifact archive.
- **Promote split out:** a dedicated `promote.yml` workflow rather than an input branch inside `release.yml`.

## Constraints & context

- Flutter pinned to **3.44.2**; Dart `^3.12.2`. App `com.sonhoang.pauz`, version `1.8.0+10`.
- Android flavors `dev` / `qc` / `prod` (`prod` has no `applicationId` suffix), entrypoints `lib/main_{dev,qc,prod}.dart`.
- Release signing already wired: `android/app/build.gradle.kts` reads `android/key.properties` when present (CI writes it from `KEYSTORE_BASE64` + passwords), else falls back to the debug key. **No signing changes needed** — Fastlane reuses this; `supply` only uploads the already-signed AAB.
- `flutter build` must run from the Flutter project root (where `pubspec.yaml` lives). Fastlane is invoked from `android/`, so lanes `cd` to the repo root for the build step and reference artifacts at repo-root paths.
- Firebase project `pauz-app-2086`; Android App Distribution app id `1:122309019551:android:a683e699d4cc7445435faa`.
- Existing secrets reused: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`, `SUPABASE_URL_PROD`, `SUPABASE_KEY_PROD`, `SUPABASE_URL_SHARED`, `SUPABASE_KEY_SHARED`, `FIREBASE_SERVICE_ACCOUNT`.
- Ruby: CI uses `ruby/setup-ruby` with bundler cache. Local has system Ruby 2.6.10 + Fastlane via Homebrew; the repo pins Fastlane through `Gemfile` so local and CI match (`bundle exec`).

## Files

| File | Action | Responsibility |
|------|--------|----------------|
| `Gemfile` / `Gemfile.lock` | create | Pin `fastlane`; run everything via `bundle exec` |
| `android/fastlane/Fastfile` | create | Android lanes: `distribute_qc`, `internal`, `promote_production` |
| `android/fastlane/Appfile` | create | `package_name` + `json_key_file` (from ENV) |
| `android/fastlane/.env.example` | create | Document the ENV vars each lane reads (no real values) |
| `ios/fastlane/Fastfile` | create | Placeholder `beta` / `release` lanes that `UI.user_error!` |
| `ios/fastlane/Appfile` | create | Bundle id placeholder for the iOS phase |
| `.github/workflows/distribute.yml` | modify | Refactor to call `fastlane android distribute_qc` |
| `.github/workflows/release.yml` | modify | Refactor build job to call `fastlane android internal`; keep verify + GitHub Release |
| `.github/workflows/promote.yml` | create | `workflow_dispatch` → `fastlane android promote_production` |
| `.github/workflows/ci.yml` | unchanged | Format/analyze/test + dev debug build |
| `.gitignore` | modify | Ignore `*.jks`, `key.properties`, `**/play-service-account.json`, `android/fastlane/.env` |

## Fastlane — Android lanes

Lanes read dynamic config from ENV so they run identically in CI and locally. A private helper centralizes the `cd` to repo root and the `flutter build` invocation.

### `distribute_qc`

- Build: `flutter build apk --release --flavor qc -t lib/main_qc.dart --build-number=$BUILD_NUMBER --dart-define SUPABASE_URL_SHARED=… --dart-define SUPABASE_KEY_SHARED=…`
- Deploy: `firebase_app_distribution(app: $FIREBASE_APP_ID, service_credentials_file: $FIREBASE_CREDENTIALS_FILE, groups: "internal", release_notes: $RELEASE_NOTES, android_artifact_type: "APK", android_artifact_path: build/app/outputs/flutter-apk/app-qc-release.apk)`
- ENV: `BUILD_NUMBER`, `RELEASE_NOTES`, `SUPABASE_URL_SHARED`, `SUPABASE_KEY_SHARED`, `FIREBASE_APP_ID`, `FIREBASE_CREDENTIALS_FILE`.

### `internal`

- Build: `flutter build appbundle --release --flavor prod -t lib/main_prod.dart --build-name=$VERSION --build-number=$BUILD_NUMBER --dart-define SUPABASE_URL_PROD=… --dart-define SUPABASE_KEY_PROD=…`
- Deploy: `upload_to_play_store(track: "internal", aab: build/app/outputs/bundle/prodRelease/app-prod-release.aab, release_status: "completed", skip_upload_apk: true, skip_upload_metadata: true, skip_upload_images: true, skip_upload_screenshots: true)`
- ENV: `VERSION`, `BUILD_NUMBER`, `SUPABASE_URL_PROD`, `SUPABASE_KEY_PROD`, `PLAY_JSON_KEY_FILE`.

### `promote_production`

- Deploy only (no rebuild): `upload_to_play_store(track: "internal", track_promote_to: "production", version_code: $VERSION_CODE, release_status: "draft", skip_upload_aab: true, skip_upload_apk: true, skip_upload_metadata: true, skip_upload_images: true, skip_upload_screenshots: true)`
- Lands a **draft** production release built from the existing internal AAB; a human completes the rollout in Play Console.
- ENV: `VERSION_CODE`, `PLAY_JSON_KEY_FILE`.

### Appfile

```ruby
json_key_file(ENV["PLAY_JSON_KEY_FILE"] || "fastlane/play-service-account.json")
package_name("com.sonhoang.pauz")
```

## Fastlane — iOS placeholder

`ios/fastlane/Fastfile` defines `beta` and `release` lanes that immediately `UI.user_error!("iOS pipeline not wired yet — see docs/superpowers/specs/2026-06-22-fastlane-cicd-design.md")`. This reserves the structure (lane names, Appfile) so the iOS phase only fills in bodies (match/certs, TestFlight, App Store) without restructuring.

## Workflow changes

### `ci.yml` — unchanged
Format/analyze/test + dev debug Android build on PR/push to `main`/`develop`.

### `distribute.yml` (refactor)
- Trigger unchanged: `workflow_dispatch` with `notes` input.
- Steps: checkout → setup Flutter → `ruby/setup-ruby` (bundler cache) → write `FIREBASE_SERVICE_ACCOUNT` secret to a file (export `FIREBASE_CREDENTIALS_FILE`) → `bundle install` → `bundle exec fastlane android distribute_qc`.
- Lane env: `BUILD_NUMBER=${{ github.run_number }}`, `RELEASE_NOTES=${{ inputs.notes }}`, `FIREBASE_APP_ID`, Supabase shared secrets.

### `release.yml` (refactor)
- `verify` job unchanged (analyze + test).
- Build/deploy job: checkout (`fetch-depth: 0`) → setup Flutter + Ruby → resolve version (existing logic) → write keystore + `key.properties` (existing logic) → write `PLAY_SERVICE_ACCOUNT_JSON` secret to a file (export `PLAY_JSON_KEY_FILE`) → `bundle install` → `bundle exec fastlane android internal` (env: `VERSION`, `BUILD_NUMBER`, Supabase prod secrets) → stage artifacts → publish GitHub Release (softprops, keep AAB/APK attached).
- Trigger unchanged: tag `v*.*.*` or `workflow_dispatch` with `version`.

### `promote.yml` (new)
- Trigger: `workflow_dispatch` with required input `version_code`.
- Steps: checkout → setup Ruby → write `PLAY_SERVICE_ACCOUNT_JSON` to file → `bundle install` → `bundle exec fastlane android promote_production` (env: `VERSION_CODE`, `PLAY_JSON_KEY_FILE`).

## Secrets

| Secret | Status | Used by |
|--------|--------|---------|
| `PLAY_SERVICE_ACCOUNT_JSON` | **new** | `internal`, `promote_production` (Play `supply`) |
| `KEYSTORE_BASE64` + `KEYSTORE_PASSWORD` + `KEY_ALIAS` + `KEY_PASSWORD` | existing | release signing |
| `SUPABASE_URL_PROD` / `SUPABASE_KEY_PROD` | existing | `internal` |
| `SUPABASE_URL_SHARED` / `SUPABASE_KEY_SHARED` | existing | `distribute_qc` |
| `FIREBASE_SERVICE_ACCOUNT` | existing | `distribute_qc` |

## Prerequisites (manual, one-time)

The pipeline cannot create or first-publish a Play app via API. Complete these before the first `internal` run:

1. **App on Play Console** — ✅ already created (`com.sonhoang.pauz`).
2. **Enable the API** — in the Google Cloud project linked to Play Console, enable **Google Play Android Developer API**.
3. **Service account** — create a service account in Google Cloud → create a JSON key. In Play Console → *Users & permissions* → invite the service-account email → grant *Release to testing tracks* (and *Release to production* for promotion). Store the JSON as the repo secret `PLAY_SERVICE_ACCOUNT_JSON`.
4. **First manual upload** — upload one AAB manually to the **internal** track in Play Console. The Play API rejects `supply` uploads until an initial release exists.
5. **Play App Signing** — confirm it is enabled and that the current keystore is the registered **upload key** (it already signs release builds).

Until these are done, `internal` will fail at the upload step; the build step still works.

## Verification

- **Fastfile syntax gate:** `bundle exec fastlane android` (lane list) runs in CI to catch Fastfile errors early.
- **Quality gates unchanged:** `flutter analyze --fatal-infos` + `flutter test` in `ci.yml` and the release `verify` job.
- **Local dry run:** `bundle exec fastlane android internal` runnable locally with a real `PLAY_JSON_KEY_FILE` once prerequisites are met.
- **First real smoke test:** the first tagged `internal` run after prerequisites confirms end-to-end Play upload; the first `distribute_qc` run confirms Firebase via Fastlane.

## Out of scope (YAGNI)

- iOS build/sign/deploy (TestFlight, App Store, match) — scaffolded only.
- Auto-promotion to production / staged rollout percentages.
- Play Store metadata/screenshots/listing management via `supply` (all `skip_upload_*: true`).
- Changes to signing, flavors, or Supabase secret wiring.
