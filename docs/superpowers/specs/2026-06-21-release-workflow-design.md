# CI + Release Workflow Design

**Date:** 2026-06-21
**Status:** Approved
**Scope:** Continuous integration + tag-driven GitHub Releases for the Pauz Flutter app. Android-only build/distribution for now.

## Goal

Give the repo a professional, low-maintenance automation baseline:

- Every PR and every push to `main` is gated on formatting, static analysis, and tests.
- Tagging a release (`vX.Y.Z`) automatically builds the production Android artifacts and publishes a GitHub Release with an auto-generated changelog.

Foundation only — store deployment (Play / App Store) and iOS builds are intentionally deferred (no Apple Developer account yet; keep all jobs on cheap Ubuntu runners).

## Constraints & context

- Flutter pinned to **3.44.2** (`.fvmrc`); Dart `^3.12.2`.
- Android uses Gradle Kotlin DSL with `dev` / `qc` / `prod` product flavors (`prod` has no applicationId suffix).
- Generated `lib/data/local/database.g.dart` is committed (force-added past the `*.g.dart` ignore), so CI does **not** need to run `build_runner`.
- Supabase config already lives in GitHub Actions secrets: `SUPABASE_URL_PROD`, `SUPABASE_KEY_PROD`, `SUPABASE_URL_SHARED`, `SUPABASE_KEY_SHARED`.
- Android release build currently signs with the **debug** key. Real release signing is wired to be opt-in via secrets, with a graceful debug fallback.
- The existing codebase is not yet `dart format`-clean (Dart 3.12 "tall-style" formatter). Introducing the format gate requires a one-time repo-wide format pass.

## Files

| File | Action | Responsibility |
|------|--------|----------------|
| `.github/workflows/ci.yml` | create | Quality gate on PR + push to `main` |
| `.github/workflows/release.yml` | create | Verify → build prod Android → publish GitHub Release on `v*.*.*` |
| `.github/dependabot.yml` | create | Weekly updates for `github-actions` + `pub` ecosystems |
| `.github/pull_request_template.md` | create | Lightweight PR checklist |
| `android/app/build.gradle.kts` | modify | Release signing from `key.properties` when present, else debug fallback |
| repo-wide Dart sources | modify | One-time `dart format` pass so the format gate is green |

## CI workflow (`ci.yml`)

- **Triggers:** `pull_request` → `main`, `push` → `main`.
- **Concurrency:** cancel superseded runs per ref.
- **Runner:** `ubuntu-latest`. No secrets (tests use fakes; `Env` falls back to empty `String.fromEnvironment`).
- **Steps:** checkout → `subosito/flutter-action@v2` (version 3.44.2, `cache: true`) → `flutter pub get` → `dart format --output=none --set-exit-if-changed .` → `flutter analyze --fatal-infos` → `flutter test`.

## Release workflow (`release.yml`)

- **Triggers:** `push` tag `v*.*.*`; `workflow_dispatch` with a `version` input (manual runs).
- **Permissions:** `contents: write` (create releases/tags).
- **Job `verify`** (`ubuntu-latest`): checkout → Flutter → `pub get` → `flutter analyze --fatal-infos` → `flutter test`.
- **Job `build-release`** (`needs: verify`):
  1. Resolve `VERSION` — from `${GITHUB_REF_NAME#v}` on tag push, or the dispatch input.
  2. Configure signing — if `KEYSTORE_BASE64` secret exists, decode it to `android/app/upload-keystore.jks` and write `android/key.properties`; otherwise emit a warning and continue (debug-signed).
  3. `flutter build apk` and `flutter build appbundle`, `--release --flavor prod -t lib/main_prod.dart`, with `--build-name=$VERSION --build-number=${{ github.run_number }}` and `--dart-define` for `SUPABASE_URL_PROD` / `SUPABASE_KEY_PROD` from secrets.
  4. Stage artifacts as `pauz-$VERSION.apk` / `pauz-$VERSION.aab`.
  5. Publish via `softprops/action-gh-release@v2`: `tag_name: v$VERSION`, `generate_release_notes: true`, `prerelease` when the version contains `-` (e.g. `1.2.0-beta.1`), attaching both artifacts.

## Android signing change

`android/app/build.gradle.kts` loads `key.properties` (git-ignored) if present and defines a `release` signing config from it. `buildTypes.release` uses that config when the file exists, else falls back to the debug config — so local debug builds and CI without the keystore keep working, and adding the four signing secrets later upgrades releases to a proper upload key with no further code change.

Required secrets to enable real signing (optional, added by the user when ready): `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.

## Versioning convention

Tags are semver `vMAJOR.MINOR.PATCH` (e.g. `v1.0.0`). The version name comes from the tag; the build number is the monotonic `github.run_number`.

## Out of scope

- iOS build/signing (no Apple Developer account).
- Store deployment (Google Play, App Store / TestFlight).
- Coverage upload (would require a Codecov token).

## Testing / verification

CI workflow files are validated by running them — there is no unit test for YAML. Local pre-merge checks: `dart format --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test` all green; `actionlint`/YAML parse on the workflow files. The release workflow is exercised by pushing the first `v*` tag after merge.
