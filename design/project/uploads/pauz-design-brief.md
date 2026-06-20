# Pauz — Design Brief

## App là gì

Pauz là mobile app giúp người làm việc sâu (dev, designer, writer) **lưu lại context công việc trong 30 giây** khi bị ngắt quãng, và **resume lại tức thì** khi quay lại. Không phải to-do app, không phải note app — là "nút pause cho não".

---

## Core action (1 flow quan trọng nhất)

```
Bị ngắt → mở app → điền 3 trường → lưu → đi họp
Xong → mở app (hoặc nhìn lock screen widget) → thấy ngay "đang làm gì + bước tiếp theo" → resume
```

---

## Branding

| | |
|---|---|
| **Tên** | Pauz |
| **Tagline** | Pause the chaos. Resume with clarity. |
| **Personality** | Calm / Minimal / Focused — không gamification, không màu sắc loạn |
| **Primary color** | `#534AB7` (purple) |
| **Vibe tham khảo** | Linear, Craft, Notion — clean, professional, dark mode friendly |

---

## Màn hình cần thiết kế (ưu tiên)

### 1. Home
- Greeting + ngày
- 2 stat card: "Focus hôm nay" + "Bị interrupt X lần"
- CTA lớn "Snapshot ngay" (màu primary)
- Danh sách snapshot gần đây
- Bottom nav: Home / Timeline / Stats / Settings

### 2. Tạo Snapshot (core flow)
- Header: "Snapshot mới" + timer đếm ngược 30s
- 3 textarea:
  - "Đang làm gì?" — tên task
  - "Đến đâu rồi?" — progress
  - "Bước tiếp theo" — next action
- Tag chips chọn nhanh (iOS, Android, Backend, Design, P1...)
- Nút "Lưu snapshot"

### 3. Confirm / Thành công
- Icon check xanh lá
- Recap 3 trường vừa nhập (read-only)
- Gợi ý về widget lock screen

### 4. Resume (Detail)
- Task name (lớn, bold)
- "Đến đâu": text mờ hơn
- **"Bước tiếp theo": in đậm nhất** — câu người dùng đọc đầu tiên
- "X phút trước" timestamp
- Nút "Bắt đầu làm việc" (màu xanh lá — khác primary)

### 5. Lock screen widget (iOS)
- Nền tối (native lock screen)
- App icon nhỏ + tên "Pauz"
- Task name (1 dòng, bold)
- Next step (1–2 dòng, mờ hơn)

### 6. Auth screen
- Logo Pauz
- 2 nút: "Đăng nhập với Google" + "Đăng nhập với Apple"
- Tagline ngắn bên dưới logo

---

## Platform

- **iOS first** (iPhone, có lock screen widget)
- Android sau
- **Dark mode** bắt buộc (target user hay làm đêm)
- **RTL ready** (app hỗ trợ Hebrew sau này)

---

## Ngôn ngữ hiển thị trong mockup

Dùng **tiếng Anh** trong mockup (en là ngôn ngữ mặc định của app). App hỗ trợ 6 ngôn ngữ thực tế nhưng design brief chỉ cần bản en.

---

## Không cần thiết kế

- Paywall (chưa có)
- Onboarding chi tiết (optional sau)
- Settings screen

---

## Màu sắc & typography gợi ý

| | |
|---|---|
| Primary | `#534AB7` (purple) — CTA, active state |
| Success | `#1D9E75` (teal) — nút Resume, confirm |
| Background | `#FFFFFF` light / `#0F0F12` dark |
| Text primary | `#1A1A1A` light / `#F0EFEB` dark |
| Text secondary | `#888780` |
| Border | 0.5px, mờ |
| Radius | 12px cards, 8px buttons |
| Font | System font (SF Pro iOS) — không cần custom |

---

## File đính kèm nên gửi kèm

Không cần file kỹ thuật. Chỉ cần:
- File này (`pauz-design-brief.md`)
- (Optional) Screenshot tham khảo: Linear app, Craft app — để minh hoạ vibe
