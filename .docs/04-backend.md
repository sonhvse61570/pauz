# 04 — Backend (Supabase)

## Auth — Google + Apple OAuth

MVP chỉ dùng 2 phương thức đăng nhập, không có password, không magic link.

### Flow
```
User tap "Đăng nhập với Google" / "với Apple"
  → supabase.auth.signInWithOAuth(provider)
  → OAuth redirect (pauz://login-callback)
  → Supabase tạo/khớp user, set session
  → authProvider (Riverpod) cập nhật → redirect Home
  → Tạo row profiles nếu lần đầu (trigger)
```

### Flutter implementation
```dart
// auth provider
Future<void> signInWithGoogle() async {
  await supabase.auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: 'pauz://login-callback',
  );
}

Future<void> signInWithApple() async {
  await supabase.auth.signInWithOAuth(
    OAuthProvider.apple,
    redirectTo: 'pauz://login-callback',
  );
}
```

### Config cần làm (mỗi flavor 1 bộ)
| Provider | Cần |
|---|---|
| **Google** | OAuth client ID (iOS + Android + Web) từ Google Cloud Console; thêm vào Supabase Auth providers |
| **Apple** | Service ID + key từ Apple Developer; bật Sign in with Apple capability; thêm vào Supabase |

> **Lưu ý**: Apple Sign In **bắt buộc** trên App Store nếu app có Google login. Làm cả hai từ đầu.

### Auto-tạo profile (trigger)
```sql
create or replace function handle_new_user()
returns trigger as $$
begin
  insert into profiles (id, display_name, locale)
  values (new.id, new.raw_user_meta_data->>'full_name', 'en');
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();
```

## Edge Functions

### `ai-summary` — tóm tắt ngày làm việc (free trong MVP)
- **Input**: danh sách snapshot trong ngày (từ JWT auth)
- **Xử lý**: gọi Claude API (key trong Supabase secrets, không expose client)
- **Output**: `{ summary, focusTime, interruptCount }`
- **Trigger**: user mở Stats tab, hoặc cron 18:00
- **Cache**: lưu Hive phía client, không gọi lại trong cùng ngày
- **i18n**: truyền `locale` của user để Claude trả summary đúng ngôn ngữ

```typescript
// supabase/functions/ai-summary/index.ts (skeleton)
Deno.serve(async (req) => {
  const { date, locale } = await req.json()
  // 1. Verify JWT → user_id
  // 2. Fetch snapshots trong ngày
  // 3. Gọi Claude API (prompt theo locale)
  // 4. Return summary
})
```

## Database triggers

```sql
-- Tự cập nhật updated_at khi snapshot thay đổi
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger snapshots_updated_at
  before update on snapshots
  for each row execute function update_updated_at();
```

## Hoãn (post-MVP)

- **RevenueCat webhook**: chỉ cần khi bật thu phí. Xem `07-monetization.md`.
- **monthly-reset function**: đi kèm giới hạn snapshot free — chưa cần vì MVP unlimited.
