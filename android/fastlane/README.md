# Fastlane — Android

Run lanes from the `android/` directory: `bundle exec fastlane android <lane>`.

## Lanes

| Lane | Trigger | What it does |
|------|---------|--------------|
| `distribute_qc` | `.github/workflows/distribute.yml` (manual) | Builds the QC APK and ships it to Firebase App Distribution (group `internal`). |
| `internal` | local / manual | Builds the prod AAB **and** uploads it to Google Play `internal` (build + `play_internal`). |
| `play_internal` | `.github/workflows/release.yml` (tag `v*.*.*`, when Play is configured) | Uploads an already-built prod AAB to Google Play `internal` (`release_status: completed`). The release workflow builds the AAB itself, then calls this only when `KEYSTORE_BASE64` + `PLAY_SERVICE_ACCOUNT_JSON` are set; otherwise the Play step is skipped and only the GitHub Release is published. |
| `promote_production` | `.github/workflows/promote.yml` (manual, input `version_code`) | Promotes the internal build to a **draft** production release; finish the rollout in Play Console. |

iOS lanes (`ios/fastlane/Fastfile`) are placeholders that error until the iOS phase.

## Required GitHub secrets

| Secret | Used by |
|--------|---------|
| `PLAY_SERVICE_ACCOUNT_JSON` | `internal`, `promote_production` |
| `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` | release signing (`internal`) |
| `SUPABASE_URL_PROD`, `SUPABASE_KEY_PROD` | `internal` |
| `SUPABASE_URL_SHARED`, `SUPABASE_KEY_SHARED` | `distribute_qc` |
| `FIREBASE_SERVICE_ACCOUNT` | `distribute_qc` |

## Google Play prerequisites (one-time)

The Play API cannot create or first-publish an app. Before the first `internal` run:

1. **App on Play Console** — already created (`com.sonhoang.pauz`).
2. **Enable the API** — in the linked Google Cloud project, enable **Google Play Android Developer API**.
3. **Service account** — create a service account + JSON key in Google Cloud. In Play Console → *Users & permissions* → invite the service-account email → grant *Release to testing tracks* (and *Release to production* for promotion). Store the JSON as the repo secret `PLAY_SERVICE_ACCOUNT_JSON`.
4. **First manual upload** — upload one AAB manually to the **internal** track; `supply` is rejected until an initial release exists.
5. **Play App Signing** — confirm it is enabled and the current keystore is the registered **upload key**.

Until these are done, `internal` succeeds at build but fails at upload.

## Local runs

Copy `fastlane/.env.example` → `fastlane/.env`, drop the service-account JSON files referenced there into `android/fastlane/`, then run a lane from `android/`. `.env` and `*-service-account.json` are git-ignored.
