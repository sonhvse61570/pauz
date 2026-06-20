# 15 — CI/CD, Testing & Migrations

> **Tại sao quan trọng**: 3 flavor + 6 ngôn ngữ + sync engine = quá nhiều thứ để build/test thủ công mỗi lần. Và sync engine là phần dễ sinh bug nhất — cần test.

## CI/CD

| | |
|---|---|
| **Chọn** | GitHub Actions (build/test) + Fastlane (deploy) |
| **Alternative** | Codemagic (UI sẵn cho Flutter, free tier 500 phút/tháng) — dễ hơn cho solo |

### Pipeline tối thiểu
```yaml
# .github/workflows/ci.yml (rút gọn)
on: [push, pull_request]
jobs:
  test:
    - flutter pub get
    - dart run build_runner build   # gen Drift + Riverpod + l10n
    - flutter analyze
    - flutter test
  build-qc:
    if: branch == 'develop'
    - flutter build apk --flavor qc -t lib/main_qc.dart
    - upload TestFlight / Firebase App Distribution
```

### Code signing
- iOS: Fastlane `match` quản lý certificate/provisioning cho 3 bundle ID
- Android: keystore riêng cho prod, debug key cho dev/qc
- Secrets lưu trong GitHub Secrets, không commit

## Testing strategy (solo dev — test cái rủi ro nhất)

Không cần 100% coverage. Tập trung vào phần **dễ sai và đắt khi sai**:

| Loại | Test gì | Vì sao |
|---|---|---|
| **Unit** | `SyncEngine`: queue, retry, last-write-wins | Sync sai = mất data user → tối quan trọng |
| **Unit** | `TodayStats.compute()`: focus time, interrupt | Logic tính toán dễ sai edge case (overnight gap) |
| **Widget** | `SnapshotForm`: validate, submit, optimistic | Core flow — phải luôn chạy |
| **Golden** | Màn chính ở locale `he` (RTL) | Bắt lỗi layout RTL tự động |
| **Integration** | Create → sync → resume end-to-end | Happy path không được vỡ |

```dart
// Ví dụ test quan trọng nhất
test('sync giữ last-write-wins theo updatedAt', () {
  final local  = snapshot(updatedAt: 100);
  final remote = snapshot(updatedAt: 200);
  expect(resolveConflict(local, remote), remote);  // remote mới hơn thắng
});
```

## Drift migrations (schema sẽ thay đổi)

Schema chắc chắn đổi sau v1 (thêm field, bảng). Drift cần migration strategy từ đầu:

```dart
// database.dart
@override
int get schemaVersion => 1;

@override
MigrationStrategy get migration => MigrationStrategy(
  onCreate: (m) => m.createAll(),
  onUpgrade: (m, from, to) async {
    if (from < 2) {
      // await m.addColumn(snapshots, snapshots.newField);
    }
  },
);
```
- Bump `schemaVersion` mỗi lần đổi schema
- Test migration với data cũ trước khi ship (đừng để user mất data khi update app)

## App icons & splash per flavor

- 3 bộ icon: Pauz Dev (badge "D"), Pauz QC (badge "Q"), Pauz (clean) — để nhìn home screen biết ngay
- Dùng `flutter_launcher_icons` + `flutter_native_splash` config theo flavor
- Splash tối giản: logo Pauz trên nền `#534AB7`

## Accessibility (a11y)

- `Semantics` label cho mọi nút icon-only
- Hỗ trợ Dynamic Type (text scale) — không hardcode font size tuyệt đối
- Contrast đạt WCAG AA (màu tím #534AB7 trên trắng OK)
- VoiceOver/TalkBack: test flow tạo snapshot bằng screen reader
- RTL (đã nói ở `12-localization.md`) cũng là một phần của a11y
