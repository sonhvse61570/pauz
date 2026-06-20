# Pauz — Overview

> App giúp "đóng gói" context công việc trong 30 giây khi bị ngắt quãng, và resume lại trong dưới 5 giây.
> Tech stack: **Flutter** + Supabase. MVP free toàn bộ (thu phí hoãn lại).

## Tóm tắt sản phẩm

| | |
|---|---|
| **One-liner** | Pause & resume deep work — lưu context khi bị interrupt, lấy lại mạch làm việc tức thì |
| **Vấn đề** | Mất TB ~23 phút để lấy lại focus sau mỗi lần ngắt quãng. Dev/designer/writer bị interrupt 4–6 lần/ngày |
| **Giải pháp** | Snapshot 3 trường (đang làm gì / đến đâu / bước tiếp theo) + widget lock screen để resume |
| **Target user** | Knowledge worker làm việc sâu: developer, designer, writer, researcher |
| **Core value** | Giảm cognitive load khi resume, và làm hiện hữu thời gian deep work thực sự |
| **Platform** | iOS first (widget mạnh hơn), Android sau |
| **Auth** | Google + Apple OAuth |
| **Ngôn ngữ** | 6: en, vi, zh, ja, es, he (có RTL) |
| **Môi trường** | dev / qc / prod (dev+qc chung Supabase) |
| **Thu phí** | ⏸️ Hoãn — MVP free toàn bộ |

## Cấu trúc tài liệu

| File | Nội dung |
|---|---|
| `00-overview.md` | Tóm tắt sản phẩm (file này) |
| `01-user-flow.md` | Bản đồ điều hướng + chi tiết từng màn hình |
| `02-technical-decisions.md` | Stack, architecture, lý do chọn từng tool |
| `03-data-model.md` | Schema Supabase + Drift local |
| `04-backend.md` | Supabase Edge Functions, Auth, Webhook |
| `05-frontend-structure.md` | Folder structure, Riverpod providers, state flow |
| `06-feature-notes.md` | Widget, offline sync, AI summary, reminder |
| `07-monetization.md` | ⏸️ Hoãn — kế hoạch thu phí tương lai |
| `08-build-plan.md` | Timeline 4 tuần, task breakdown từng ngày |
| `09-risks.md` | Rủi ro và cách giảm thiểu |
| `10-roadmap.md` | Post-MVP roadmap |
| `11-environments.md` | 3 môi trường dev / qc / prod (flavors) |
| `12-localization.md` | Đa ngôn ngữ (6: en, vi, zh, ja, es, he + RTL) |
| `13-analytics-monitoring.md` | PostHog analytics + Sentry crash |
| `14-compliance-privacy.md` | Account deletion, privacy, App Store |
| `15-cicd-testing.md` | CI/CD, testing, Drift migrations, a11y |

---

## Branding

| | |
|---|---|
| **Tên app** | Pauz |
| **Tagline** | Pause the chaos. Resume with clarity. |
| **Domain** | pauz.app |
| **App Store name** | Pauz — Focus & Resume |
| **Bundle ID** | app.pauz.ios |
| **Android package** | app.pauz.android |
| **Primary color** | #534AB7 (purple) |
| **Tone** | Calm, minimal, professional — không gamification nặng |

## Slogan options

- *"Pause the chaos. Resume with clarity."* — premium, quốc tế
- *"Your brain deserves a bookmark."* — playful, memorable
- *"30 seconds to save your flow."* — functional, rõ value prop
