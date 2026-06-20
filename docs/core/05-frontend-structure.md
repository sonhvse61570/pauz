# 05 — Frontend Structure (Flutter)

## Folder structure

```
lib/
├── main_dev.dart            # entry: flavor dev
├── main_qc.dart             # entry: flavor qc
├── main_prod.dart           # entry: flavor prod
├── bootstrap.dart           # khởi tạo chung 3 flavor
├── app/
│   ├── router.dart              # go_router config + deep links
│   ├── env.dart                 # config theo flavor (dev/qc/prod)
│   └── theme.dart               # màu, typography, spacing
├── features/
│   ├── onboarding/
│   │   ├── onboarding_screen.dart
│   │   └── permission_screen.dart
│   ├── home/
│   │   └── home_screen.dart
│   ├── snapshot/
│   │   ├── snapshot_create_screen.dart   # core flow
│   │   ├── snapshot_confirm_screen.dart
│   │   ├── snapshot_detail_screen.dart   # resume
│   │   └── widgets/
│   │       ├── snapshot_form.dart
│   │       └── tag_picker.dart
│   ├── timeline/
│   │   └── timeline_screen.dart
│   ├── stats/
│   │   └── stats_screen.dart
│   ├── settings/
│   │   └── settings_screen.dart
│   └── auth/
│       └── auth_screen.dart      # 2 nút: Google + Apple
├── l10n/
│   ├── app_en.arb               # template
│   └── app_vi.arb
├── data/
│   ├── local/
│   │   ├── database.dart        # Drift schema + generated
│   │   └── sync_queue.dart      # offline queue
│   ├── remote/
│   │   └── supabase_service.dart
│   └── repositories/
│       ├── snapshot_repository.dart
│       └── project_repository.dart
├── providers/                   # Riverpod
│   ├── snapshot_provider.dart
│   ├── stats_provider.dart
│   ├── auth_provider.dart       # Google + Apple OAuth
│   └── locale_provider.dart     # đổi ngôn ngữ runtime
├── services/
│   ├── sync_engine.dart         # local ↔ remote sync
│   ├── widget_bridge.dart       # home_widget data push
│   └── reminder_service.dart    # local notifications
└── shared/
    ├── widgets/
    │   ├── snapshot_card.dart
    │   └── stat_card.dart
    └── extensions/
        └── datetime_ext.dart

ios/
└── PauzWidget/         # WidgetKit target (Swift)
    ├── PauzWidget.swift
    └── PauzWidgetBundle.swift

android/
└── app/src/main/kotlin/.../
    └── PauzWidget.kt   # Glance widget (Kotlin)
```

## Riverpod providers

### `snapshotsProvider`
```dart
// StreamProvider — reactive, đọc trực tiếp từ Drift
final snapshotsProvider = StreamProvider.autoDispose<List<Snapshot>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchRecentSnapshots();
});
```

### `todayStatsProvider`
```dart
final todayStatsProvider = Provider.autoDispose<TodayStats>((ref) {
  final snapshots = ref.watch(snapshotsProvider).valueOrNull ?? [];
  return TodayStats.compute(snapshots);
  // tính focusTime, interruptCount, avgInterruptDuration
});
```

### `localeProvider`
```dart
// Đổi ngôn ngữ runtime, lưu lựa chọn vào Hive
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>(
  (ref) => LocaleNotifier(),
);
// setLocale('vi') → MaterialApp.router rebuild với locale mới
```

### `authProvider` (Google + Apple)
```dart
final authProvider = StreamProvider<User?>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange
      .map((event) => event.session?.user);
});

// signInWithGoogle() / signInWithApple() qua supabase.auth.signInWithOAuth
```

## State flow — tạo snapshot

```
User submit form
  │
  ▼
snapshotRepository.create(snapshot)
  ├─► Drift.insert()           [tức thì, isSynced = false]
  ├─► Riverpod stream update   [UI cập nhật ngay]
  ├─► widgetBridge.update()    [widget lock screen cập nhật]
  └─► syncEngine.scheduleSync() [background, retry nếu offline]
  │
  ▼
router.go('/snapshot/confirm')
```

## Deep link routing (go_router)

```dart
// pauz://snapshot/[id] — tap từ widget
GoRoute(
  path: '/snapshot/:id',
  builder: (ctx, state) => SnapshotDetailScreen(
    id: state.pathParameters['id']!,
  ),
),
```

## Navigation scheme

```
/                        → HomeScreen
/snapshot/create         → SnapshotCreateScreen
/snapshot/:id            → SnapshotDetailScreen
/snapshot/confirm        → SnapshotConfirmScreen
/timeline                → TimelineScreen
/stats                   → StatsScreen
/settings                → SettingsScreen
/auth                    → AuthScreen (Google + Apple)
/onboarding              → OnboardingScreen
```
