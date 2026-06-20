## Final review fixes

### Fix 1: Render confirm widget hint (`confirmWidgetHint`)

**File:** `lib/features/snapshot/snapshot_confirm_screen.dart`

Added a static widget hint container below the recap card and above the `Spacer`/Done button. The hint renders unconditionally (does not depend on snapshot data), matching the app's calm/minimal style:

- Rounded container with `kCardRadius`
- Subtle primary tint background (`AppColors.primary` at 10% alpha)
- Primary-tinted border (`AppColors.primary` at 25% alpha)
- `Icons.lock_outline` icon in `AppColors.primary`
- `t.confirmWidgetHint` text in `AppColors.textSecondary` at 12.5pt

No inline hex values; all colors use `AppColors` constants from `theme.dart`.

### Fix 2: Phase 2 re-stamp obligation comments

**File:** `lib/data/repositories/snapshot_repository.dart`

Added a two-line comment immediately above the `userId` assignment in `SnapshotRepository.create()`:

```
// Phase 2: re-stamp this userId from the device UUID to the real auth.uid()
// on first login before the initial sync push (see spec §4.2 / §10).
```

**File:** `lib/data/local/device_user.dart`

Added a one-line pointer comment above `DeviceUser.getOrCreateId()`:

```
// Phase 2: replace the returned UUID with the real auth.uid() on first login.
```

No behavior changes — comments only.

### Verification

**`fvm flutter analyze`:** No issues found (ran in 1.7s)

**`fvm flutter test`:** All 25 tests passed

## Final review fixes

### Fix 1: RestampService re-stamps on every login (removed permanent Hive flag)

**File:** `lib/services/restamp_service.dart`

Removed the one-shot guard (`_doneKey` constant, `_box.get(_doneKey) == 'true'` early-return, and `_box.put(_doneKey, 'true')` write). Removed the `settingsBox` constructor param and `_box` field entirely. The underlying `AppDatabase.restampUserId` is idempotent-by-data (only rewrites rows WHERE `userId == deviceId`), so removing the flag is safe and fixes the bug where snapshots created while signed out were never re-stamped on a later re-login, causing Supabase RLS to reject the push and stall the sync queue.

**File:** `lib/providers/providers.dart`

Removed `settingsBox: ref.watch(settingsBoxProvider)` from `restampServiceProvider`.

### Fix 2: syncControllerProvider logs sync errors instead of swallowing them

**File:** `lib/providers/providers.dart`

Added `import 'dart:developer'` and wrapped the `restampIfNeeded` + `syncNow` calls in the `authStateProvider` listener with a try/catch that calls `log('sync failed', name: 'sync', error: e)`. Errors are logged (not rethrown) so a stalled-queue or RLS failure is visible in the debug log without breaking the listener.

### New regression test

**File:** `test/services/restamp_service_test.dart`

Added: `re-stamp runs again after sign-out→write→re-login (regression: no permanent flag)`

- Constructs `RestampService(db: db, deviceUser: device, now: () => 9000)` (no settingsBox).
- First login: one device snapshot re-stamped, returns 1.
- Simulates sign-out→offline write: inserts a new snapshot stamped with `deviceId`.
- Second call to `restampIfNeeded('auth-1')`: asserts returns 1, new row's userId becomes 'auth-1', and a push op was enqueued for it.

### Verification

**`fvm flutter analyze`:** No issues found (ran in 2.8s)

**`fvm flutter test`:** All 44 tests passed (including the new regression test)
