# 01 — User Flow

## Bản đồ điều hướng

```
Launch
  │
  ├─ First time ──► Onboarding (3 màn) ──► Permission (notif) ──► Home
  │
  └─ Returning ───► Home
                      │
   ┌──────────────────┼─────────────────────┬──────────────┐
   ▼                  ▼                      ▼              ▼
Create Snapshot   Timeline             Stats          Settings
   │                  │                                    │
   ▼                  ▼                                    ▼
Confirm           Snapshot Detail                    Paywall (Pro)
   │                  │
   ▼                  ▼
(Widget hint)      Resume ──► Bắt đầu làm việc ──► Home
```

## Chi tiết từng màn hình

### Onboarding (chỉ lần đầu)
- Màn 1: "Bạn mất 23 phút mỗi lần bị ngắt quãng" — nêu vấn đề
- Màn 2: "Đóng gói context trong 30 giây" — demo snapshot
- Màn 3: "Resume ngay từ màn hình khóa" — demo widget
- Kết thúc: xin quyền notification (không bắt buộc, có thể skip)

### Home
- Stats hôm nay: focus time, số lần interrupt
- CTA chính "Snapshot ngay" (màu primary, nổi bật nhất)
- Danh sách snapshot gần đây (tap để resume)
- Bottom nav: Home / Timeline / Stats / Settings

### Create Snapshot (core flow)
- 3 trường text: `task`, `progress`, `next_step`
- Timer đếm ngược 30s (signal, không phải hard limit)
- Tag chips chọn nhanh
- Chỉ cần điền trường 1 là lưu được
- Nice-to-have: paste link đính kèm

### Confirm
- Recap 3 trường vừa nhập
- Prompt nhẹ về widget lock screen
- Về home hoặc xem widget

### Timeline
- List snapshot theo ngày, group by date
- Filter theo tag / project
- Mỗi item: task, thời gian, trạng thái (active / resumed)
- Tap → Snapshot Detail

### Snapshot Detail / Resume
- Hiển thị đầy đủ 3 trường + thời gian đã trôi qua
- "Bước tiếp theo" in đậm — câu đầu tiên để bắt đầu lại
- Nút "Bắt đầu làm việc" (đánh dấu `resumed_at`)
- Link đính kèm (nếu có) mở được

### Stats
- Focus time theo ngày/tuần
- Số interrupt trung bình
- Phân bổ thời gian theo tag/project
- AI summary cuối ngày (Pro)

### Settings
- Account, sync status
- Reminder settings
- Quản lý tags/projects
- Upgrade to Pro

### Paywall
- Free: 10 snapshot/tháng, không sync, không widget
- Pro $4.99/tháng: unlimited, sync, widget, AI summary
