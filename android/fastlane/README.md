# Fastlane — Android

Run lanes from the `android/` directory: `bundle exec fastlane android <lane>`.

## Current status (2026-06-23)

| Flow | State |
|------|-------|
| Firebase App Distribution (`distribute_qc`) | ✅ **Verified working** — run #27991190149 built + uploaded the QC APK to the `internal` group. |
| Google Play internal (`release.yml` → `play_internal`) | 🟡 Secrets + release signing ready & verified; **blocked on one-time Play Console setup** (below). |
| Production (`promote_production`) | 🟡 Code ready; needs *Release to production* permission + completed store listing. |

## Lanes

| Lane | Trigger | What it does |
|------|---------|--------------|
| `distribute_qc` | `.github/workflows/distribute.yml` (manual) | Builds the QC APK and ships it to Firebase App Distribution (group `internal`). |
| `internal` | local / manual | Builds the prod AAB **and** uploads it to Google Play `internal` (build + `play_internal`). |
| `play_internal` | `.github/workflows/release.yml` (tag `v*.*.*`, when Play is configured) | Uploads an already-built prod AAB to Google Play `internal` (`release_status: completed`). The release workflow builds the AAB itself, then calls this only when `KEYSTORE_BASE64` + `PLAY_SERVICE_ACCOUNT_JSON` are set; otherwise the Play step is skipped and only the GitHub Release is published. |
| `promote_production` | `.github/workflows/promote.yml` (manual, input `version_code`) | Promotes the internal build to a **draft** production release; finish the rollout in Play Console. |

iOS lanes (`ios/fastlane/Fastfile`) are work-in-progress (TestFlight/App Store) and need Apple credentials + an `ios-release.yml` workflow before they run.

## Required GitHub secrets

| Secret | Used by | Notes |
|--------|---------|-------|
| `PLAY_SERVICE_ACCOUNT_JSON` | `internal`, `promote_production` | Google SA `play-console-api@pauz-500101`. |
| `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` | release signing (`internal`) | See **Keystore** below. |
| `SUPABASE_URL_PROD`, `SUPABASE_KEY_PROD` | `internal` | Project `pauz` (`aucxqlgyjccwcfucdyog`). |
| `SUPABASE_URL_SHARED`, `SUPABASE_KEY_SHARED` | `distribute_qc` | Project `pauz-dev-qc` (`jsorvrnjrsbawbcvewjn`). |
| `FIREBASE_SERVICE_ACCOUNT` | `distribute_qc` | Firebase SA `firebase-adminsdk-fbsvc@pauz-app-2086` (same project as the App Distribution app — no cross-project IAM needed). |

All secrets are currently set. Manage with `gh secret set <NAME> < file` / `gh secret list`.

## Keystore (release signing)

The upload keystore lives at `android/app/upload-keystore.jks` (alias `upload`), with
passwords in `android/key.properties`. Both are git-ignored — **back them up off-machine**;
losing them means you can no longer ship updates (recoverable only if Play App Signing
is enabled, by resetting the upload key).

To (re)generate one — note JDK 17 `keytool` produces **PKCS12** keystores, which use a
**single password** for both store and key; using different ones makes Gradle fail with
`Get Key failed: Given final block not properly padded`:

```bash
PW=$(openssl rand -base64 24 | tr -d '/+=' | head -c 28)
keytool -genkeypair -v -keystore android/app/upload-keystore.jks -storetype PKCS12 \
  -storepass "$PW" -keypass "$PW" -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Pauz, OU=Mobile, O=Son Hoang, C=VN"

cat > android/key.properties <<EOF
storePassword=$PW
keyPassword=$PW
keyAlias=upload
storeFile=upload-keystore.jks
EOF

# Push to GitHub
base64 -i android/app/upload-keystore.jks | gh secret set KEYSTORE_BASE64
printf '%s' "$PW"     | gh secret set KEYSTORE_PASSWORD
printf '%s' "$PW"     | gh secret set KEY_PASSWORD
printf '%s' "upload"  | gh secret set KEY_ALIAS
```

Gradle (`android/app/build.gradle.kts`) signs the release build with this key only when
`android/key.properties` exists; otherwise it falls back to the debug key.

## Google Play prerequisites (one-time)

The Play API cannot create or first-publish an app. Before the first `internal` run:

1. **App on Play Console** — already created (`com.sonhoang.pauz`).
2. **Enable the API** — in Google Cloud project `pauz-500101`, enable **Google Play Android Developer API**.
3. **Service account** — in Play Console → *Users & permissions* → invite `play-console-api@pauz-500101.iam.gserviceaccount.com` → grant *Release to testing tracks* (and *Release to production* for promotion).
4. **First manual upload** — upload one AAB manually to the **internal** track; `supply` is rejected until an initial release exists.
5. **Play App Signing** — confirm it is enabled and this keystore is the registered **upload key**.

Until these are done, `internal` succeeds at build but fails at upload.

## Release notes (changelogs)

Per-locale release notes live in `metadata/android/<lang>/changelogs/`:

- `<versionCode>.txt` — notes for that exact build (e.g. `11.txt`).
- `default.txt` — fallback used for any versionCode without its own file. Because
  CI sets `versionCode = github.run_number`, **`default.txt` is what most CI
  releases upload** — keep it evergreen.

`play_internal` and `promote_production` upload these (`skip_upload_changelogs: false`)
while leaving the store listing text untouched (`skip_upload_metadata: true`).

Locales: `en-US`, `vi`, `iw-IL` (Hebrew — Play's legacy code), `es-ES`, `ko-KR`,
`ja-JP`, `zh-CN`. **Every locale here must also exist in the Play store listing**,
otherwise `supply` errors on the missing language — add them under *Store presence
→ Main store listing → Manage translations*, or delete the unused locale folder.
Each file is capped at 500 characters.

## Firebase App Distribution setup

- Firebase project: `pauz-app-2086`; app id `1:122309019551:android:a683e699d4cc7445435faa`.
- Testers are managed by the **`internal`** group in the Firebase console (App Distribution → Testers & Groups).
- The SA JSON (`FIREBASE_SERVICE_ACCOUNT`) needs the *Firebase App Distribution Admin* role on the project.

## Local runs

1. `cd <repo-root> && bundle install` (once — installs fastlane + the Firebase plugin from the root `Gemfile`).
2. Copy `fastlane/.env.example` → `fastlane/.env` and drop the two service-account JSONs into `android/fastlane/` (`play-service-account.json`, `firebase-service-account.json`). `.env` and `*-service-account.json` are git-ignored.
3. Fill the four `SUPABASE_*` values. Fetch them from the linked Supabase projects with:

   ```bash
   supabase projects api-keys --project-ref jsorvrnjrsbawbcvewjn   # SHARED (dev/qc)
   supabase projects api-keys --project-ref aucxqlgyjccwcfucdyog   # PROD
   ```

   Use the `sb_publishable_*` key (the `default` entry); the URL is `https://<project-ref>.supabase.co`.
4. Bump `BUILD_NUMBER` / `VERSION_CODE` on every Play upload — it must strictly increase and never be reused.
5. Run a lane from `android/`:

   ```bash
   cd android
   bundle exec fastlane android distribute_qc        # Firebase App Distribution
   bundle exec fastlane android internal             # Google Play internal (needs Play setup above)
   bundle exec fastlane android promote_production    # internal -> production draft
   ```
