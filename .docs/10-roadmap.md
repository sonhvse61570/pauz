# 10 — Post-MVP Roadmap

## Sau launch (tháng 2–3)

- **Android widget**: hoàn thiện Glance widget sau khi iOS ổn định
- **Export data**: xuất snapshots ra CSV/JSON (Pro feature, giúp retain user)
- **Link preview**: khi paste URL → tự fetch title (GitHub PR, Jira, Notion)
- **Keyboard shortcut**: iOS keyboard extension để tạo snapshot nhanh hơn

## Tháng 3–6

- **Desktop companion** (Flutter Desktop): snapshot từ máy tính — đây là nơi dev bị interrupt nhiều nhất. Flutter Desktop tái dùng được ~70% codebase, không phải viết lại.
- **Projects & dashboard**: xem focus time theo project qua tuần/tháng
- **Calendar integration**: detect trước giờ họp → gợi ý tạo snapshot ("Họp sau 10 phút, lưu context trước?")

## Tháng 6–12 (nếu traction tốt)

- **Team mode / B2B**: context handoff khi đồng nghiệp nghỉ hoặc đổi ca — đây là use case lớn cho engineering team. Pricing: per-seat subscription.
- **Integrations**:
  - GitHub: tự điền `task` từ PR/issue đang mở
  - Linear/Jira: link ticket tự resolve thành tên task
  - Notion: resume snapshot mở đúng trang Notion liên quan
- **Apple Watch / Wear OS**: tạo snapshot bằng giọng nói, xem next_step từ cổ tay

## Pivot options (nếu C2C không traction)

Nếu consumer không đủ conversion, B2B là hướng pivot tự nhiên:

- **Enterprise**: bán cho công ty có remote team → context handoff là pain point thật
- **Edu**: sinh viên research, viết thesis bị interrupt nhiều — use case gần giống dev
- **White-label**: bán SDK/API cho productivity app khác tích hợp "snapshot" như một feature

---

*Đừng build roadmap trước khi có 100 users dùng thường xuyên. Mọi thứ sau MVP là giả thuyết cho đến khi có data.*
