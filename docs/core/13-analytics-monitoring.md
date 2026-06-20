# 13 — Analytics & Monitoring

> **Tại sao quan trọng**: rủi ro #1 của Pauz là habit formation. Trong `09-risks.md` đã nói "nếu D7 retention < 30% thì pivot". Nhưng không có analytics thì **không đo được D7** → không biết khi nào phải pivot. Đây là phần thiếu nghiêm trọng nhất của spec trước đó.

## Analytics — PostHog

| | |
|---|---|
| **Chọn** | PostHog (open-source, privacy-friendly, free tier 1M events/tháng) |
| **Vì sao** | Self-host được nếu cần; không bán data như Firebase; có funnel + retention chart sẵn |
| **Package** | `posthog_flutter` |

### Sự kiện cần track (tối thiểu)

| Event | Khi nào | Vì sao |
|---|---|---|
| `app_opened` | Mở app | DAU, retention base |
| `snapshot_created` | Lưu snapshot | Core action — đo engagement |
| `snapshot_resumed` | Tap "Bắt đầu làm việc" | **Đo giá trị thật**: user có quay lại không |
| `reminder_received` | Notification gửi | Mẫu số cho conversion |
| `reminder_tapped` | Tap notification | Reminder có hiệu quả không |
| `widget_tapped` | Resume từ widget | Killer feature có được dùng không |
| `onboarding_completed` | Xong onboarding | Funnel đầu phễu |
| `language_changed` | Đổi ngôn ngữ | Hiểu phân bố ngôn ngữ thực |

### Metric phải theo dõi

- **D1 / D7 / D30 retention** — chỉ số sống còn
- **Snapshots/user/ngày** — engagement depth
- **Resume rate** = `snapshot_resumed / snapshot_created` (giá trị cốt lõi)
- **Reminder CTR** = `reminder_tapped / reminder_received`

> Chỉ track event hành vi, **không** track nội dung snapshot (task/progress là dữ liệu riêng tư). Tôn trọng privacy = giữ niềm tin.

## Crash & error monitoring — Sentry

| | |
|---|---|
| **Package** | `sentry_flutter` |
| **Vì sao** | Bắt crash + lỗi production tự động; không có cái này thì user crash mà bạn không biết |

```dart
// bootstrap.dart
await SentryFlutter.init((options) {
  options.dsn = Env.sentryDsn;
  options.environment = Env.flavor.name;  // dev/qc/prod tách riêng
  options.tracesSampleRate = Env.isProd ? 0.2 : 1.0;
});
```

- Tách theo environment (dev/qc/prod) để không lẫn noise
- Đính kèm flavor + locale vào mỗi report để debug nhanh

## Chi phí cần kiểm soát

- **PostHog**: free 1M events/tháng — đủ cho < 5K users
- **Sentry**: free 5K errors/tháng
- **Claude API (ai-summary)**: rate-limit phía edge function — tối đa 1 summary/user/ngày, cache Hive. Với 6 ngôn ngữ, prompt dài hơn → để mắt cost khi scale
