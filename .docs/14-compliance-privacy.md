# 14 — Compliance & Privacy

> **Tại sao quan trọng**: thiếu mấy thứ ở đây sẽ bị **App Store reject** hoặc vi phạm luật. Đây là phần bắt buộc, không phải nice-to-have.

## ⚠️ Account deletion (Apple bắt buộc)

Từ 2022, Apple **yêu cầu** mọi app cho tạo tài khoản phải cho **xoá tài khoản ngay trong app**. Pauz có đăng nhập Google/Apple → bắt buộc có.

- Settings → "Xoá tài khoản" → confirm → gọi xoá
- Xoá toàn bộ: `auth.users` (cascade), `snapshots`, `projects`, local Drift, Hive
- Edge function `delete-account`:
```sql
-- cascade đã set qua FK references; chỉ cần xoá auth user
-- Supabase: supabase.auth.admin.deleteUser(userId) trong edge function
```
- Sau khi xoá: clear local DB, sign out, về màn onboarding

## Privacy policy & consent

| Cần | Chi tiết |
|---|---|
| **Privacy policy URL** | Bắt buộc cho App Store + Google Play. Host tại `pauz.app/privacy` |
| **App Privacy nutrition label** | Khai báo trong App Store Connect: thu thập gì (email từ OAuth, analytics event), dùng làm gì |
| **Analytics consent** | EU (GDPR): xin consent trước khi bật PostHog, hoặc dùng cookieless mode |
| **Data minimization** | Không track nội dung snapshot; chỉ event hành vi |

## Data export (GDPR — quyền của user)

- Settings → "Xuất dữ liệu" → tạo file JSON toàn bộ snapshots + projects
- Không bắt buộc kỹ thuật nhưng GDPR yêu cầu; làm sớm rẻ hơn
- Bonus: cũng là feature giữ chân user (họ thấy data là của mình)

## Permissions — xin đúng lúc

| Permission | Khi nào xin | Cách |
|---|---|---|
| Notification | Sau onboarding, không phải lúc mở app lần đầu | Giải thích lợi ích trước (pre-permission screen) rồi mới xin |
| (Không cần) camera/location/contacts | — | Pauz không cần → không xin → ít friction, dễ duyệt |

## App Store / Play Store checklist

- [ ] Account deletion in-app
- [ ] Privacy policy URL live
- [ ] App Privacy label khai báo đúng
- [ ] Sign in with Apple (vì đã có Google)
- [ ] Screenshots cho en + vi (các ngôn ngữ khác optional lúc đầu)
- [ ] Mô tả app + keywords theo ngôn ngữ
- [ ] Age rating (Pauz: 4+)
- [ ] Support URL + marketing URL

## Bảo mật

- RLS bật trên mọi bảng (đã có trong `03-data-model.md`)
- API key (Claude) chỉ trong Supabase secrets, không bao giờ client
- OAuth secret không commit (trong `env/`, đã `.gitignore`)
- Anon key của Supabase được phép expose (đó là thiết kế của Supabase + RLS)
