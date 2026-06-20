# 08 — Build Plan (4 tuần)

> MVP scope: **free toàn bộ**, không thu phí. Tập trung validate thói quen người dùng.
>
> ⏱️ **Lưu ý timeline**: với 6 ngôn ngữ + RTL + analytics + compliance, scope đã lớn hơn 4 tuần ban đầu. Plan giờ là **5 tuần**. Nếu muốn về 4 tuần: launch chỉ en+vi, hoãn analytics sang sau launch (nhưng KHÔNG hoãn account deletion — Apple bắt buộc).

## Nguyên tắc

- **Tuần 1 offline hoàn toàn**: core loop không phụ thuộc service nào. Nếu sau tuần 1 bạn không muốn dùng app của chính mình → điều chỉnh trước.
- **i18n + flavors từ ngày 1**: hai thứ tốn công nhất nếu retrofit. Làm đúng từ đầu.
- **Widget để tuần 3**: cần core loop ổn trước khi đụng phần phức tạp nhất.

---

## Tuần 1 — Core loop + nền tảng (offline only)

**Mốc**: tạo + xem + resume snapshot hoạt động offline, chạy được flavor dev, có sẵn khung i18n.

| Ngày | Công việc |
|---|---|
| 1 | Setup Flutter; **3 flavors (dev/qc/prod)** + `Env` config + entry points; go_router; theme |
| 2 | **i18n setup** (gen-l10n, app_en.arb + app_vi.arb); Drift schema + code-gen; Riverpod cơ bản |
| 3 | `snapshot_create_screen`: 3 trường, timer 30s, tag picker (string từ ARB) |
| 4 | Home screen: stat cards, recent list, CTA |
| 5 | Confirm + Snapshot Detail/Resume screen, `resumed_at` tracking |
| 6 | Timeline screen: group by date, filter tag |
| 7 | Polish, test local (dev flavor), kiểm tra không hardcode string |

---

## Tuần 2 — Cloud & auth (Google + Apple)

**Mốc**: đăng nhập Google/Apple chạy, data sync đa thiết bị, cả 3 env hoạt động.

| Ngày | Công việc |
|---|---|
| 8 | Supabase: local stack cho dev + 2 hosted project (qc/prod); schema, RLS, trigger auto-profile |
| 9 | **Google Sign In** qua `supabase.auth.signInWithOAuth`; config OAuth client các flavor |
| 10 | **Apple Sign In**; deep link `pauz://login-callback`; auth UI 2 nút |
| 11 | `SyncEngine`: sync_queue, flush khi online, optimistic update |
| 12 | `SnapshotRepository` nối Drift ↔ Supabase, last-write-wins |
| 13 | Test offline → online, multi-device sync |
| 14 | Test auth + sync trên cả dev/qc/prod, verify env isolation |

---

## Tuần 3 — Widget & polish

**Mốc**: widget lock screen resume được, reminder chạy.

| Ngày | Công việc |
|---|---|
| 15 | `home_widget`, `widget_bridge.dart`, truyền data sang native |
| 16 | iOS WidgetKit: Widget Extension, đọc App Group, render `task` + `next_step` |
| 17 | iOS deep link `pauz://snapshot/:id`, test widget → app end-to-end |
| 18 | Stats screen: focus time, interrupt count, phân bổ theo tag |
| 19 | `ReminderService`: lifecycle observer + flutter_local_notifications, max 2/ngày |
| 20 | Link đính kèm, Projects management, **rà soát toàn bộ string sang ARB** |
| 21 | Polish: animation, loading/empty/error states |

---

## Tuần 4 — AI + analytics

**Mốc**: AI summary chạy, analytics + crash reporting hoạt động, đo được retention.

| Ngày | Công việc |
|---|---|
| 22 | Edge Function `ai-summary` + Claude API (free), cache Hive, truyền locale |
| 23 | **Language picker**; hoàn thiện dịch en + vi; test runtime; **test RTL với `he`** |
| 24 | **PostHog**: track 8 event cốt lõi; **Sentry**: crash reporting theo env |
| 25 | Onboarding 3 màn + pre-permission screen (notification) |
| 26 | App icons + splash theo 3 flavor; banner môi trường dev/qc |
| 27 | Unit test SyncEngine + TodayStats; widget test SnapshotForm |
| 28 | Golden test RTL; fix bug; review toàn bộ string đã vào ARB |

---

## Tuần 5 — Compliance & launch (pre-launch hardening)

**Mốc**: vượt qua App Store review, launch.

| Ngày | Công việc |
|---|---|
| 29 | **Account deletion** (Apple bắt buộc): edge function + UI Settings |
| 30 | **Data export** (GDPR) + Privacy policy host tại `pauz.app/privacy` |
| 31 | App Privacy nutrition label; analytics consent (GDPR cookieless) |
| 32 | CI/CD GitHub Actions (build qc tự động) hoặc Codemagic |
| 33 | TestFlight beta (flavor qc), gửi 5–10 người dùng thật, thu feedback |
| 34 | Fix bug từ feedback; App Store screenshots (en + vi); mô tả 2 ngôn ngữ |
| 35 | Build flavor prod, submit review; chuẩn bị Show HN + Product Hunt |

> Bản dịch `zh / ja / es / he` làm song song hoặc tuần sau launch (chỉ điền ARB, không đụng code).

---

## pubspec.yaml — packages chính

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:        # i18n
    sdk: flutter
  intl: any

  # Navigation
  go_router: ^13.0.0

  # State
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0

  # Local DB + cache
  drift: ^2.18.0
  sqlite3_flutter_libs: ^0.5.0
  hive_flutter: ^1.1.0

  # Remote + auth
  supabase_flutter: ^2.5.0      # Google + Apple OAuth built-in
  dio: ^5.4.0

  # Widget bridge
  home_widget: ^0.5.0

  # Notifications
  flutter_local_notifications: ^17.0.0

  # Analytics + monitoring
  posthog_flutter: ^4.0.0
  sentry_flutter: ^8.0.0

  # Utils
  connectivity_plus: ^6.0.0
  uuid: ^4.4.0
  flutter_launcher_icons: ^0.13.0   # icon theo flavor
  flutter_native_splash: ^2.4.0

dev_dependencies:
  drift_dev: ^2.18.0
  build_runner: ^2.4.0
  riverpod_generator: ^2.3.0
  flutter_flavorizr: ^2.2.0     # generate native flavor config

flutter:
  generate: true                # bật gen-l10n
```

> Đã **bỏ** `purchases_flutter` (RevenueCat) khỏi MVP. Thêm lại khi bật thu phí — xem `07-monetization.md`.
