# 06 — Key Feature Implementation Notes

## Widget lock screen (killer feature)

Đây là tính năng khó nhất về kỹ thuật và cũng là điểm khác biệt lớn nhất của app.

### Kiến trúc
```
Flutter (widget_bridge.dart)
  └─► home_widget package
        ├─► iOS: shared App Group (NSUserDefaults)
        │         └─► WidgetKit (Swift) đọc + render
        └─► Android: SharedPreferences
                      └─► Glance AppWidget (Kotlin) đọc + render
```

### Data truyền sang widget
```dart
// widget_bridge.dart
Future<void> updateWidget(Snapshot snapshot) async {
  await HomeWidget.saveWidgetData('task', snapshot.task);
  await HomeWidget.saveWidgetData('nextStep', snapshot.nextStep ?? '');
  await HomeWidget.saveWidgetData('snapshotId', snapshot.id);
  await HomeWidget.saveWidgetData('updatedAt', snapshot.updatedAt.toString());
  await HomeWidget.updateWidget(
    iOSName: 'PauzWidget',
    androidName: 'PauzWidget',
  );
}
```

### iOS — WidgetKit (Swift)
- Tạo Widget Extension target trong Xcode
- Đọc data từ App Group shared UserDefaults
- Hiển thị 2 trường: `task` (bold) + `next_step`
- Deep link `pauz://snapshot/{id}` khi tap
- Hỗ trợ lock screen widget (WidgetFamily: `.accessoryRectangular`)

### Android — Glance (Kotlin)
- App Widget provider đọc từ SharedPreferences
- Layout đơn giản: 2 Text composable
- PendingIntent deep link khi tap

### Lưu ý quan trọng
`home_widget` chỉ lo phần truyền data. UI widget phải code native. Làm iOS trước vì widget lock screen có giá trị cao hơn và WidgetKit API ổn định hơn Glance.

---

## Offline sync engine

### Nguyên tắc: Drift là source of truth cho UI

```dart
// sync_engine.dart
class SyncEngine {
  final Database db;
  final SupabaseService remote;

  void initialize() {
    // Listen kết nối mạng
    Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) {
        _flushQueue();
      }
    });
  }

  Future<void> scheduleSync(SyncOperation op) async {
    await db.syncQueue.insert(op);   // luôn persist trước
    if (await _hasConnection()) {
      await _flushQueue();
    }
  }

  Future<void> _flushQueue() async {
    final ops = await db.syncQueue.getPending();
    for (final op in ops) {
      try {
        await remote.execute(op);
        await db.syncQueue.markDone(op.id);
        await db.snapshots.markSynced(op.rowId);
      } catch (e) {
        // giữ trong queue, retry lần sau
      }
    }
  }
}
```

### Conflict resolution
- Strategy: **last-write-wins** theo `updated_at` (millis)
- Lý do: 1 user, ít concurrent device, không cần CRDT
- Server reject nếu `updated_at` remote > local → client fetch lại

---

## AI summary (Pro)

```dart
// stats_screen.dart — chỉ gọi khi is_pro = true
Future<String> fetchAiSummary(DateTime date) async {
  // 1. Check cache Hive trước
  final cached = Hive.box('ai_cache').get(date.toIso8601String());
  if (cached != null) return cached;

  // 2. Gọi Edge Function
  final res = await dio.post(
    '${Env.supabaseUrl}/functions/v1/ai-summary',
    data: {'date': date.toIso8601String()},
    options: Options(headers: {'Authorization': 'Bearer $token'}),
  );

  // 3. Cache kết quả
  Hive.box('ai_cache').put(date.toIso8601String(), res.data['summary']);
  return res.data['summary'];
}
```

---

## Push reminder (habit formation)

Đây là **rủi ro lớn nhất** của sản phẩm: app chỉ có giá trị nếu user nhớ dùng đúng lúc.

### Chiến lược
```dart
// reminder_service.dart
class ReminderService {
  // Detect interrupt: app vào background sau N phút active
  void onAppPause(Duration activeTime) {
    if (activeTime > const Duration(minutes: 25)) {
      _scheduleInterruptReminder();
    }
  }

  Future<void> _scheduleInterruptReminder() async {
    // Nhắc sau 2 phút nếu chưa có snapshot
    await flutterLocalNotificationsPlugin.zonedSchedule(
      0,
      'Vừa bị ngắt?',
      'Snapshot lại trước khi quên mạch làm việc',
      tz.TZDateTime.now(tz.local).add(const Duration(minutes: 2)),
      ...
    );
  }

  // Giới hạn: tối đa 2 reminder/ngày, tắt được trong Settings
}
```

### A/B test thông điệp (sau launch)
- Variant A: "Vừa bị ngắt? Snapshot lại trước khi quên"
- Variant B: "23 phút để lấy lại focus. Lưu context ngay?"
- Variant C: "Tiếp tục từ đâu? Ghi lại trong 30 giây"

---

## Time tracking (tự động)

Không cần user bấm start/stop. Tính từ khoảng cách giữa các snapshot:

```dart
// stats_provider.dart
TodayStats compute(List<Snapshot> snapshots) {
  final today = snapshots.where((s) =>
    s.createdAt.day == DateTime.now().day
  ).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  Duration focusTime = Duration.zero;
  for (int i = 1; i < today.length; i++) {
    final gap = today[i].createdAt.difference(today[i-1].createdAt);
    // Gap < 4h tính là focus time (loại overnight)
    if (gap < const Duration(hours: 4)) {
      focusTime += gap;
    }
  }

  return TodayStats(
    focusTime: focusTime,
    interruptCount: today.length,
    avgInterruptDuration: today
        .where((s) => s.resumedAt != null)
        .map((s) => s.resumedAt!.difference(s.createdAt))
        .fold(Duration.zero, (a, b) => a + b),
  );
}
```
