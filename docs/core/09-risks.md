# 09 — Risks & Mitigation

| Rủi ro | Mức độ | Giảm thiểu |
|---|---|---|
| **Habit formation** — user quên dùng app đúng lúc | Cao | Reminder thông minh detect interrupt (lifecycle observer); onboarding nhấn mạnh "snapshot trước khi quên"; A/B test thông điệp sau launch |
| Widget cần code native 2 nền tảng (Swift + Kotlin) | Trung bình | `home_widget` lo phần data; làm iOS trước (giá trị cao hơn, WidgetKit ổn định hơn Glance); Android widget sau |
| App Store reject vì thiếu Apple Sign In | Thấp | Thêm Apple Sign In ngay từ đầu (App Store yêu cầu nếu có bất kỳ social login nào) |
| Sync conflict | Thấp | Last-write-wins đủ cho 1 user ít concurrent; nếu sau này có team mode mới cần CRDT |
| Không có OTA update như Expo | Thấp | Dùng Shorebird nếu cần hotfix khẩn; hoặc chấp nhận chu kỳ App Store review (~24h) |
| Drift code-gen learning curve | Thấp | Schema đơn giản, `build_runner watch` chạy nền; theo doc Drift là đủ |
| OAuth config sai giữa 3 env (redirect URL, client ID) | Trung bình | Mỗi flavor 1 bộ OAuth credential; checklist redirect URL; test login từng env trước khi merge |
| i18n bị hardcode string lọt lưới | Trung bình | Rà soát cuối tuần 3; lint rule cấm string literal trong widget; review ARB coverage |
| Nhầm môi trường (chạy prod khi định dev) | Thấp | App name + icon khác nhau theo flavor (Pauz Dev/QC/Pauz); banner môi trường ở debug build |
| **Layout vỡ ở RTL (Hebrew)** | Trung bình | Dùng directional API từ đầu; golden test locale `he`; test 1 thiết bị thật trước launch |
| **App Store reject thiếu account deletion** | Cao | Account deletion là blocker — làm trong tuần 5 trước khi submit; có trong checklist `14-compliance-privacy.md` |
| **Không đo được retention → không biết khi nào pivot** | Cao | PostHog track D1/D7/D30 + resume rate từ ngày launch; xem `13-analytics-monitoring.md` |
| Chi phí AI summary tăng theo 6 ngôn ngữ | Thấp | Rate-limit 1 summary/user/ngày + cache Hive; theo dõi cost dashboard |
| Scope phình to (6 lang + compliance) | Trung bình | Phân kỳ: launch en+vi, dịch khác sau; account deletion không hoãn được |
| Supabase free tier hết quota | Thấp | Free tier rất rộng (500MB DB, 2GB transfer); chỉ cần upgrade khi >1K DAU |

## Rủi ro lớn nhất: habit formation

App này khác hầu hết productivity app ở chỗ: **giá trị xuất hiện vào đúng khoảnh khắc bị ngắt quãng** — không phải khi user chủ động mở app. Nếu không giải quyết được điểm này, app chỉ là glorified notepad.

### Các lever cần thử theo thứ tự

1. **Reminder từ lifecycle**: detect khi app background sau >25 phút → schedule notification 2 phút sau. Không spam: skip nếu đã có snapshot trong 30 phút qua.
2. **Widget luôn hiện trên lock screen**: user nhìn thấy context cũ → nhớ app tồn tại.
3. **Onboarding kỳ vọng đúng**: màn cuối onboarding hỏi "Bạn thường bị interrupt lúc mấy giờ?" → schedule reminder theo thói quen.
4. **Streak nhỏ**: "3 ngày liên tiếp có snapshot" → badge nhẹ, không gamification nặng.

Nếu sau 2 tuần dùng thật mà D7 retention < 30% → pivot UX trước khi launch rộng.
