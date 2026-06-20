# 12 — Localization (đa ngôn ngữ)

Dùng cơ chế chính thức của Flutter (`gen-l10n` + ARB). Tách string ra ngoài từ **ngày 1**.

## Ngôn ngữ hỗ trợ (6)

| Locale | Ngôn ngữ | Hướng chữ | Ghi chú |
|---|---|---|---|
| `en` | English | LTR | Mặc định / template / fallback |
| `vi` | Tiếng Việt | LTR | — |
| `zh` | 中文 (giản thể) | LTR | Simplified; `zh-Hant` (phồn thể) để sau |
| `ja` | 日本語 | LTR | — |
| `es` | Español | LTR | — |
| `he` | עברית (Hebrew) | **RTL** | ⚠️ Phải xử lý layout RTL — xem mục dưới |

## Setup

### `l10n.yaml`
```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
output-class: L10n
nullable-getter: false
```

### `pubspec.yaml`
```yaml
dependencies:
  flutter_localizations:
    sdk: flutter
  intl: any
flutter:
  generate: true
```

### Supported locales
```dart
supportedLocales: const [
  Locale('en'), Locale('vi'), Locale('zh'),
  Locale('ja'), Locale('es'), Locale('he'),
],
```

## ARB files (6 file)

```
lib/l10n/
├── app_en.arb   (template — đầy đủ key nhất)
├── app_vi.arb
├── app_zh.arb
├── app_ja.arb
├── app_es.arb
└── app_he.arb
```

Ví dụ một key qua các ngôn ngữ:
```jsonc
// app_en.arb
{ "snapshotNow": "Snapshot now", "fieldTask": "What are you doing?" }
// app_vi.arb → "Snapshot ngay" / "Đang làm gì?"
// app_zh.arb → "立即快照" / "你在做什么？"
// app_ja.arb → "今すぐ保存" / "何をしていますか？"
// app_es.arb → "Capturar ahora" / "¿Qué estás haciendo?"
// app_he.arb → "צלם עכשיו" / "?מה אתה עושה"
```

## ⚠️ RTL support (cho Hebrew)

Đây là phần **dễ bị bỏ sót nhất**. Flutter tự lật layout theo `Directionality`, nhưng chỉ khi code đúng cách:

### Quy tắc bắt buộc
1. **Dùng directional properties**, không dùng left/right:
   - `EdgeInsetsDirectional.only(start: 16)` thay vì `EdgeInsets.only(left: 16)`
   - `AlignmentDirectional.centerStart` thay vì `Alignment.centerLeft`
   - `PositionedDirectional` thay vì `Positioned`
2. **Icon có hướng** (mũi tên back, chevron): `Icons.arrow_back` tự lật trong RTL. Icon custom phải set `matchTextDirection: true`.
3. **Native widget** (iOS WidgetKit / Android Glance): cũng phải hỗ trợ RTL — set `environment(\.layoutDirection)` trên iOS, `View.LAYOUT_DIRECTION_LOCALE` trên Android.
4. **Test thật**: chạy app với locale `he`, kiểm tra mọi màn hình — text align phải, padding lật đúng, không có element lệch.

### Number/date trong RTL
- Vẫn dùng `intl` (`DateFormat`, `NumberFormat`) theo locale — tự xử lý đúng

## Đổi ngôn ngữ runtime (Riverpod + Hive)

```dart
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>(
  (ref) => LocaleNotifier(),
);

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(_load());
  static Locale _load() {
    final code = Hive.box('settings').get('locale', defaultValue: 'en');
    return Locale(code);
  }
  void setLocale(String code) {
    Hive.box('settings').put('locale', code);
    state = Locale(code);  // MaterialApp rebuild, RTL tự áp dụng nếu là 'he'
  }
}
```

## Language picker (Settings)

- List 6 ngôn ngữ, hiển thị tên bản ngữ (English, Tiếng Việt, 中文, 日本語, Español, עברית)
- Mặc định lần đầu: theo `Platform.localeName`, fallback `en`
- Áp dụng ngay, không cần restart

## Quy tắc kỷ luật

1. **Không bao giờ hardcode string hiển thị** — mọi text vào ARB
2. `en` luôn là template đầy đủ; key thiếu ở locale khác tự fallback về `en`
3. AI summary (edge function) nhận `locale` để trả kết quả đúng ngôn ngữ
4. Date/time/number dùng `intl` theo locale
5. Mọi padding/align dùng directional API (để RTL hoạt động)
6. Test `he` trên ít nhất 1 thiết bị thật trước khi launch

## Phân kỳ dịch (thực tế cho solo dev)

- **Launch ngay**: `en` + `vi` (bạn tự dịch chuẩn)
- **Tuần sau launch**: `zh`, `ja`, `es`, `he` — dùng dịch máy + nhờ native speaker review, hoặc thuê dịch ngắn (string ít)
- Cấu trúc đã sẵn 6 locale, thêm bản dịch chỉ là điền ARB — không đụng code
