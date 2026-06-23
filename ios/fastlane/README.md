# Fastlane — iOS

Run lanes from the `ios/` directory: `bundle exec fastlane ios <lane>`.

> **Status: scaffolded, not yet runnable.** Requires an Apple Developer Program
> membership ($99/yr) + the secrets below. The CI workflow
> (`.github/workflows/ios-release.yml`) is **gated** — it skips and finishes
> green until those secrets are set, so it never blocks CI in the meantime.

## Lanes

| Lane | What it does |
|------|--------------|
| `beta` | Builds the prod IPA (`lib/main_prod.dart`) and uploads it to **TestFlight**. |
| `release` | Builds the prod IPA and uploads it to **App Store Connect** (does not auto-submit for review). |

Signing is **automatic**: `xcodebuild` resolves the distribution certificate and
provisioning profile from Apple using the App Store Connect API key, so there is
no `match` certs repo or `.p12` to manage. The bundle id is `com.sonhoang.pauz`.

## Required GitHub secrets

| Secret | Notes |
|--------|-------|
| `ASC_KEY_ID` | App Store Connect API key id. |
| `ASC_ISSUER_ID` | App Store Connect API issuer id. |
| `ASC_KEY_P8` | The `AuthKey_<id>.p8` file contents, **base64-encoded** (`base64 -i AuthKey_XXX.p8 \| pbcopy`). |
| `APPLE_TEAM_ID` | 10-char Developer Portal team id. |
| `SUPABASE_URL_PROD`, `SUPABASE_KEY_PROD` | Already set; reused for the prod dart-defines. |

Create the API key at App Store Connect → *Users and Access* → *Integrations* →
*App Store Connect API* (role: App Manager or Admin). Download the `.p8` once.

## One-time Apple setup (before the first run)

1. Enroll in the **Apple Developer Program** and accept the latest agreements.
2. In App Store Connect, **create the app record** for `com.sonhoang.pauz`.
3. Create the **App Store Connect API key**, set the 4 secrets above.
4. First TestFlight build: run the **iOS Release** workflow (lane `beta`). Apple
   auto-creates the signing cert + profile on the first signed build.

## Local runs

1. `cd <repo-root> && bundle install` (once).
2. Copy `fastlane/.env.example` → `fastlane/.env`, fill it in, and drop the
   `AuthKey_<id>.p8` into `ios/fastlane/AuthKey.p8`. `.env` and `*.p8` are git-ignored.
3. Create `ios/fastlane/ExportOptions.plist` (git-ignored):

   ```bash
   cat > ios/fastlane/ExportOptions.plist <<'EOF'
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
     <key>method</key><string>app-store</string>
     <key>signingStyle</key><string>automatic</string>
     <key>teamID</key><string>YOUR_TEAM_ID</string>
     <key>destination</key><string>export</string>
   </dict>
   </plist>
   EOF
   ```
4. Run a lane from `ios/`:

   ```bash
   cd ios
   bundle exec fastlane ios beta       # -> TestFlight
   bundle exec fastlane ios release    # -> App Store Connect
   ```

Local automatic signing also needs the `.p8` at `~/.appstoreconnect/private_keys/AuthKey_<id>.p8`
so `xcodebuild` can find it (CI does this automatically).
