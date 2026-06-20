# 07 — Monetization

> ⏸️ **HOÃN — không nằm trong MVP.** MVP free toàn bộ để tập trung validate thói quen người dùng.
> File này giữ lại làm kế hoạch tương lai, kích hoạt sau khi chứng minh được retention (D7 > 30%).
> Khi bật thu phí: thêm lại `purchases_flutter`, tạo RevenueCat webhook, bật `monthly-reset` function.

---


## Free vs Pro

| Tính năng | Free | Pro ($4.99/th) |
|---|---|---|
| Snapshot/tháng | 10 | Unlimited |
| Cloud sync | ✗ | ✓ |
| Widget lock screen | ✗ | ✓ |
| AI summary cuối ngày | ✗ | ✓ |
| Timeline & search | ✓ (local only) | ✓ |
| Time tracking | ✓ (local only) | ✓ |
| Export data | ✗ | ✓ |

## Số liệu cần đạt

| Metric | Mục tiêu |
|---|---|
| Break-even | ~200 Pro subscribers |
| Target Y1 | $1K MRR (~200 users) |
| Target Y2 | $5K MRR (~1,000 users) |
| Free → Pro conversion | 5–8% (benchmark productivity app) |
| Churn tháng | < 5% |

## RevenueCat implementation

```dart
// main.dart
await Purchases.configure(PurchasesConfiguration(Env.revenueCatKey));

// pro_gate_provider.dart
final proGateProvider = FutureProvider<bool>((ref) async {
  final info = await Purchases.getCustomerInfo();
  return info.entitlements.active.containsKey('pro');
});

// paywall_screen.dart
final offerings = await Purchases.getOfferings();
final monthly = offerings.current?.monthly;
await Purchases.purchasePackage(monthly!);
```

## Paywall design

- **Trigger**: user tạo snapshot thứ 10 trong tháng → paywall mềm (không khóa data đã có)
- **Không**: popup ngay khi mở app, không upsell trong core flow
- **Có**: badge nhỏ "Pro" ở tính năng widget/AI summary, link "Upgrade" trong Settings
- **Tone**: "Bạn đã tạo 10 snapshots tháng này. Nâng lên Pro để tiếp tục không giới hạn."

## RevenueCat → Supabase webhook

```
POST /functions/v1/revenuecat-webhook
Headers: X-RevenueCat-Secret: [shared secret]
Body: { event: "INITIAL_PURCHASE" | "RENEWAL" | "CANCELLATION", ... }

→ UPDATE profiles
    SET is_pro = [true/false],
        pro_expires_at = [expiry]
  WHERE id = [user_id]
```
