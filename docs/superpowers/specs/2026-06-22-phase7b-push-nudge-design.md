# Phase 7B — Push "Unresumed Snapshot Nudge" + Firebase App Distribution

**Date:** 2026-06-22
**Status:** Approved (design)
**Ships as:** v1.8.0 (Android push live; iOS push code-complete but gated on APNs)
**Depends on:** Phase 7A (reminder action routing reused for the push "Resume" tap).

## Goal

Re-engage users who captured a snapshot but never came back to resume it. A scheduled server job finds snapshots that are still `active` and untouched for a threshold (~18h), and sends a push notification with a **Resume** action deep-linking the snapshot. Plus: a Firebase App Distribution lane to ship test builds to a tester group.

## Firebase project (already provisioned)

- Project: **`pauz-app-2086`** (created via `firebase projects:create`, owner `sonhoang2395@gmail.com`).
- Apps to register: Android `com.sonhoang.pauz` (prod) + `.dev` + `.qc`; iOS `com.sonhoang.pauz`.
- Transport: **`firebase_messaging`** (FCM). On iOS, FCM relays through APNs (needs an APNs key — see "iOS gating").

## Decisions

### Flavor strategy
One Firebase project, **three Android apps** (one per flavor package). Flavor-specific `google-services.json` placed under `android/app/src/{dev,qc,prod}/`. iOS has a single bundle (`com.sonhoang.pauz`); iOS flavors are not wired, so one `GoogleService-Info.plist`.

### Client (Flutter)
- Deps: `firebase_core`, `firebase_messaging`. Generated `lib/firebase_options.dart` (gitignored API keys are acceptable for FCM client config — they are not secrets).
- Init `Firebase.initializeApp` in `bootstrap.dart` (guarded: skip cleanly if config absent, so tests/CI without Firebase still run).
- **Token registration:** a `PushTokenService` that, on auth login (and on `onTokenRefresh`), requests notification permission (reuse the existing permission UX), gets the FCM token, and upserts it into Supabase `device_tokens`. On logout / account deletion, delete the device's row.
- **Message handling:** foreground + notification-tap. A tapped push carries `route: /snapshot/{id}`; reuse the existing reminder/router deep-link path so "Resume" lands on the detail screen. Background/terminated taps handled via `FirebaseMessaging.onMessageOpenedApp` + `getInitialMessage`.
- **Testability:** FCM calls behind an injectable `PushGateway` interface (+ fake); `PushTokenService` is unit-tested against a fake gateway and a fake remote.

### Backend (Supabase)
- **Migration `0004_device_tokens.sql`:** table `device_tokens(user_id uuid, token text primary key, platform text, updated_at timestamptz)`, RLS so a user only sees/writes their own rows; `profiles`/`auth.users` FK on `user_id`.
- **Edge function `unresumed-nudge`** (Deno): query snapshots `status='active'` AND `created_at < now()-18h` AND `resumed_at is null`, join `device_tokens`, dedupe one nudge per snapshot (a `nudged_at` column on `snapshots`, migration `0004`), and send FCM HTTP v1 messages. Auth: service-role key (function secret). FCM auth: a **Firebase service-account JSON** stored as the function secret `FCM_SERVICE_ACCOUNT` (minted from the Firebase console / `gcloud`).
- **Schedule:** `pg_cron` runs hourly, calling the edge function via `pg_net` (or Supabase scheduled functions if available). Migration enables `pg_cron`/`pg_net` and registers the job.

### Firebase App Distribution
- A GitHub Actions lane (extend `release.yml` or a new `distribute.yml`): on a tag or manual dispatch, build the prod (or qc) APK and upload via the Firebase CLI `appdistribution:distribute` (or `wzieba/Firebase-Distribution-Github-Action`) to a tester **group** (e.g. `internal`). Auth via a `FIREBASE_TOKEN`/service-account secret + the Firebase App ID.

## iOS gating (explicit)

iOS push will **not** function until an **APNs authentication key (`.p8`)** from an Apple Developer account is uploaded to Firebase (Project Settings → Cloud Messaging). The client code, `GoogleService-Info.plist`, and `device_tokens` flow are all implemented; only APNs activation is deferred. Android push is fully live.

## User-provided inputs required (cannot be derived)

1. **`FCM_SERVICE_ACCOUNT`** JSON — minted from the Firebase project; set as the Supabase edge-function secret. (I'll give exact commands; you run them or paste the JSON.)
2. **App Distribution auth** — a `FIREBASE_TOKEN` (`firebase login:ci`) or service account, added as a GitHub secret; plus a tester email/group.
3. (Later) **APNs `.p8` key** for iOS push.

## Files (high level)

- `pubspec.yaml`, `lib/firebase_options.dart` (generated), `android/app/src/{dev,qc,prod}/google-services.json`, `ios/Runner/GoogleService-Info.plist`, `android/build.gradle.kts` + `android/app/build.gradle.kts` (google-services plugin), `lib/bootstrap.dart` (Firebase init), `lib/services/push_gateway.dart` (+ fake), `lib/services/push_token_service.dart`, `lib/data/remote/device_token_remote.dart`, `lib/providers/providers.dart` (wiring), `supabase/migrations/0004_device_tokens.sql`, `supabase/functions/unresumed-nudge/index.ts`, `.github/workflows/distribute.yml`.

## Testing

- Unit: `PushTokenService` (registers on login, upserts token, deletes on logout) against fakes; deep-link parse for push `route`.
- Manual (Android, dev flavor, emulator with Google Play): receive a test push from the Firebase console → tapping opens the snapshot; run the edge function manually against a seeded old `active` snapshot → device receives the nudge.
- Gate: `dart format`, `flutter analyze --fatal-infos`, `flutter test`; `assembleDevDebug`.

## Out of scope

- iOS push activation (APNs key).
- Rich/data-only message campaigns beyond the unresumed nudge.
- Play Store / TestFlight distribution (App Distribution only).

## Branch & release

Branch `feature/phase-7b-push` off `develop`. Gitflow: feature → `develop` (PR) → `main` (PR) → tag `v1.8.0`. Constraints: no co-author trailer; English artifacts; format/analyze/test clean per commit.
