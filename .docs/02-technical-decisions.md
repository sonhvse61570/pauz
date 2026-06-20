# 02 — Technical Decisions

## Stack

| Quyết định | Lựa chọn | Lý do | Đánh đổi |
|---|---|---|---|
| Framework | **Flutter** | 1 codebase iOS + Android, hiệu năng gần native, hot reload, UI control tốt | Không có OTA built-in (cần Shorebird nếu muốn hotfix) |
| Backend | **Supabase** | Postgres + RLS + Auth + Edge Functions, free tier rộng, có `supabase_flutter` chính thức | Vendor lock-in nhẹ |
| **Auth** | **Google + Apple OAuth** | Đăng nhập 1 chạm, không cần quản lý password; Supabase hỗ trợ cả hai provider sẵn | Cần config OAuth credentials cho mỗi env |
| **Đa ngôn ngữ** | **Flutter gen-l10n (intl + ARB)** | Chuẩn chính thức, type-safe, tách string ra ARB từ ngày 1 | Phải kỷ luật không hardcode string |
| **Môi trường** | **3 flavors: dev / qc / prod** | Tách data + config theo môi trường, test an toàn trước khi lên prod | Setup ban đầu phức tạp hơn |
| Local storage | **Drift (SQLite) + Hive** | Drift cho reactive query offline-first; Hive cho key-value (settings, locale, cache) | Drift có learning curve nhẹ (code-gen) |
| Sync strategy | **Local-first, background sync** | Snapshot phải lưu được tức thì kể cả mất mạng | Cần tự build sync layer |
| State | **Riverpod** | Chuẩn hiện đại — lo cả UI state lẫn async cache, dễ test | Cần làm quen provider pattern |
| Networking | **supabase_flutter + dio** | supabase_flutter cho CRUD/auth; dio cho gọi edge function | — |
| Navigation | **go_router** | Declarative, deep link sẵn cho widget tap (`pauz://`) | — |
| Widget | **home_widget + native (WidgetKit/Glance)** | `home_widget` bridge data Flutter→native; vẫn viết Swift + Kotlin cho UI widget | Phải đụng native 2 nền tảng |
| AI summary | **Claude API qua Edge Function** | Không expose API key client-side; free trong MVP | Thêm 1 edge function |
| Push/reminder | **flutter_local_notifications** | Local notification scheduled — đủ dùng, không cần FCM server | — |
| ~~Payments~~ | **Hoãn (post-MVP)** | MVP free toàn bộ để tập trung validate product. Xem `07-monetization.md` để biết plan tương lai | — |

## Tại sao local-first là quyết định quan trọng nhất

App này có giá trị đúng vào *khoảnh khắc bị ngắt* — và khoảnh khắc đó có thể không có mạng (đang di chuyển, trong thang máy, signal yếu). Nếu snapshot phụ thuộc network, app sẽ fail đúng lúc cần nhất. Vì vậy:

1. Mọi write vào Drift (local) trước, UI cập nhật ngay qua reactive stream
2. Sync engine đẩy lên Supabase ở background khi có mạng (`connectivity_plus` detect)
3. Conflict hiếm (1 user, ít concurrent) → last-write-wins theo `updated_at`

## Ba quyết định mới (MVP scope)

- **Free toàn bộ**: không paywall, không giới hạn snapshot. Mục tiêu MVP là validate xem người dùng có hình thành thói quen không — thu phí chỉ có ý nghĩa sau khi chứng minh được retention.
- **Auth chỉ Google + Apple**: bỏ magic link để giảm friction. 2 nút, 1 chạm, xong. Apple Sign In bắt buộc cho App Store khi đã có Google.
- **i18n + flavors từ ngày 1**: hai thứ này cực kỳ tốn công nếu retrofit về sau. Làm đúng từ đầu rẻ hơn nhiều.

## Architecture

```
┌─────────────────────────────────────────────┐
│                   Flutter                     │
│   (flavor: dev / qc / prod — env config)      │
│  ┌────────────┐  ┌──────────┐  ┌──────────┐  │
│  │  Screens   │  │ Riverpod │  │ Native   │  │
│  │ (go_router)│◄─┤providers │  │ Widgets  │  │
│  │  + l10n    │  └────┬─────┘  │ (Widget  │  │
│  └────────────┘       │        │  Kit/    │  │
│         ▲             ▼        │  Glance) │  │
│         │      ┌──────────────┐└────┬─────┘  │
│         │      │ Repository + │     │        │
│         │      │ Sync engine  │     │home_   │
│  ┌──────┴──────┐      │             │widget  │
│  │ Drift SQLite │◄────┘             │        │
│  │  + Hive      │◄──────────────────┘        │
│  └─────────────┘                             │
└────────────────────┬─────────────────────────┘
                     │ HTTPS (background)
                     ▼
┌─────────────────────────────────────────────┐
│   Supabase (dev+qc chung 1, prod riêng)        │
│  Postgres + RLS │ OAuth (Google/Apple)        │
│                 │ Edge Functions → ai-summary  │
└─────────────────────────────────────────────┘
```
