# Phase 7B — Push activation checklist

All Phase 7B **code** is merged and builds. Push is **live on Android** once the
steps below are done. iOS push is code-complete but waits on an APNs key.

Firebase project: **`pauz-app-2086`** (apps: `com.sonhoang.pauz`(+`.dev`/`.qc`), iOS `com.sonhoang.pauz`).

## 1. Backend — device tokens + nudge job (Supabase)

```bash
# Apply the migration to each project (dev/qc shared, prod)
supabase link --project-ref <shared-ref> && supabase db push
supabase link --project-ref <prod-ref>   && supabase db push

# Mint a Firebase service account with the "Firebase Cloud Messaging API" enabled:
#   Firebase console → Project settings → Service accounts → Generate new private key
# Set it (and project id) as edge-function secrets, then deploy:
supabase secrets set FCM_SERVICE_ACCOUNT="$(cat ~/Downloads/pauz-app-2086-*.json)"
supabase secrets set FCM_PROJECT_ID=pauz-app-2086
supabase functions deploy unresumed-nudge
```

Schedule it hourly (pg_cron + pg_net) in the Supabase SQL editor:

```sql
select cron.schedule(
  'unresumed-nudge-hourly', '0 * * * *',
  $$ select net.http_post(
       url := 'https://<project-ref>.supabase.co/functions/v1/unresumed-nudge',
       headers := jsonb_build_object('Authorization','Bearer ' || '<service-role-key>')
     ); $$
);
```

## 2. Firebase App Distribution (GitHub Actions)

- Create a Google service account with **Firebase App Distribution Admin** on `pauz-app-2086`; download its JSON.
- Add GitHub repo secret **`FIREBASE_SERVICE_ACCOUNT`** = that JSON.
- In the Firebase console → App Distribution, create a tester group named **`internal`** and add tester emails.
- Run the **Distribute** workflow (Actions tab → "Distribute (Firebase App Distribution)" → Run).

## 3. iOS push (deferred — needs Apple Developer account)

- Create an APNs auth key (`.p8`) in the Apple Developer portal.
- Upload it in Firebase console → Project settings → Cloud Messaging → Apple app configuration.
- Add the Push Notifications + Background Modes (remote notifications) capabilities to the iOS Runner target.
- No Dart changes needed — `firebase_messaging` and the token flow already handle iOS.

## Verify (Android)

- Build/run the **prod or qc** flavor on a device/emulator with Google Play services, sign in → a row appears in `device_tokens`.
- Firebase console → Cloud Messaging → send a test to the device token → tapping opens the snapshot.
- Seed an `active` snapshot with `created_at` > 18h old, no `resumed_at`, run `unresumed-nudge` → device receives the nudge; `nudged_at` is set.
