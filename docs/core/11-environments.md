# 11 — Environments (dev / qc / prod)

3 flavor riêng về app/config, nhưng **dev và qc dùng chung 1 Supabase**, prod tách riêng. Tổng 2 Supabase project → khít free tier.

## Tổng quan

| Flavor | Mục đích | App name | Bundle ID | Supabase |
|---|---|---|---|---|
| **dev** | Code hằng ngày | Pauz Dev | app.pauz.dev | **Shared project (dev+qc)** |
| **qc** | Test / beta | Pauz QC | app.pauz.qc | **Shared project (dev+qc)** |
| **prod** | Người dùng thật | Pauz | app.pauz | Project riêng |

> **Free tier**: Supabase free cho 2 hosted project. dev+qc = 1 project, prod = 1 project → vừa khít, không tốn phí.
>
> dev và qc trỏ về cùng URL/key. Phân biệt nhau bằng app name, bundle ID, và debug flags — không phân biệt data. Tradeoff: dev có thể vô tình làm bẩn data qc, nhưng với solo dev thì chấp nhận được và đơn giản hơn nhiều.

## Env config

```dart
// lib/app/env.dart
enum Flavor { dev, qc, prod }

class Env {
  static late Flavor flavor;
  static late String supabaseUrl;
  static late String supabaseAnonKey;
  static late String appName;
  static bool get isProd => flavor == Flavor.prod;

  static void init(Flavor f) {
    flavor = f;
    switch (f) {
      // dev + qc dùng chung Supabase (SHARED)
      case Flavor.dev:
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED');
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED');
        appName = 'Pauz Dev';
      case Flavor.qc:
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_SHARED');
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_SHARED');
        appName = 'Pauz QC';
      case Flavor.prod:
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL_PROD');
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_KEY_PROD');
        appName = 'Pauz';
    }
  }
}
```

## Entry points

```dart
// lib/main_dev.dart   → void main() => bootstrap(Flavor.dev);
// lib/main_qc.dart    → void main() => bootstrap(Flavor.qc);
// lib/main_prod.dart  → void main() => bootstrap(Flavor.prod);
```

```dart
// lib/bootstrap.dart — chung cho cả 3
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  Env.init(flavor);
  await Supabase.initialize(url: Env.supabaseUrl, anonKey: Env.supabaseAnonKey);
  await Hive.initFlutter();
  runApp(const ProviderScope(child: PauzApp()));
}
```

## Secrets (không commit — chỉ 2 bộ)

```jsonc
// env/dev.json  (dev + qc dùng chung backend)
{ "SUPABASE_URL_SHARED": "https://shared.supabase.co", "SUPABASE_KEY_SHARED": "..." }
// env/qc.json   (giống dev về Supabase, khác app name)
{ "SUPABASE_URL_SHARED": "https://shared.supabase.co", "SUPABASE_KEY_SHARED": "..." }
// env/prod.json
{ "SUPABASE_URL_PROD": "https://prod.supabase.co", "SUPABASE_KEY_PROD": "..." }
```
> Thêm `env/` vào `.gitignore`. Commit `env/example.json` làm mẫu.

## Run commands

```bash
flutter run   --flavor dev  -t lib/main_dev.dart  --dart-define-from-file=env/dev.json
flutter run   --flavor qc   -t lib/main_qc.dart   --dart-define-from-file=env/qc.json
flutter build ipa --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

## Setup native flavors

- **iOS**: Xcode → 3 scheme + 3 config, bundle ID suffix
- **Android**: `build.gradle` → `productFlavors { dev {} qc {} prod {} }` + `applicationIdSuffix`
- Dùng `flutter_flavorizr` để generate phần native tự động

## OAuth credentials theo env

- dev + qc dùng chung Supabase nên **chung OAuth config** (nhưng vẫn cần redirect URL khớp từng bundle ID)
- prod cần OAuth client riêng (Google client ID + Apple Service ID)
- Tổng: 2 bộ OAuth (shared cho dev/qc, riêng cho prod)

## Banner môi trường (tránh nhầm)

```dart
// Hiện banner góc màn hình khi KHÔNG phải prod
if (!Env.isProd) {
  // Banner "DEV" / "QC" màu cam ở góc — không bao giờ nhầm môi trường
}
```
