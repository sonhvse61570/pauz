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
