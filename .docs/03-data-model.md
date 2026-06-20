# 03 — Data Model

## Supabase (remote)

### Bảng `profiles`
```sql
create table profiles (
  id             uuid primary key references auth.users(id),
  display_name   text,
  is_pro         boolean default false,        -- giữ cho tương lai, MVP không dùng
  pro_expires_at timestamptz,
  monthly_count  int default 0,                -- hoãn (đi kèm thu phí)
  reminder_enabled boolean default true,
  locale         text default 'en',          -- ngôn ngữ ưa thích
  created_at     timestamptz default now()
);
```

### Bảng `projects`
```sql
create table projects (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid references auth.users(id) not null,
  name       text not null,
  color      text default '#534AB7',
  created_at timestamptz default now()
);
```

### Bảng `snapshots` (core)
```sql
create table snapshots (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid references auth.users(id) not null,
  project_id  uuid references projects(id),
  task        text not null,       -- "đang làm gì"
  progress    text,                -- "đến đâu rồi"
  next_step   text,                -- "bước tiếp theo"
  tags        text[] default '{}',
  links       jsonb default '[]',  -- [{label, url}]
  status      text default 'active', -- active | resumed | archived
  created_at  timestamptz default now(),
  updated_at  timestamptz default now(),
  resumed_at  timestamptz          -- để tính interrupt duration
);

create index idx_snapshots_user_created
  on snapshots(user_id, created_at desc);
```

### RLS policies (bắt buộc cho mọi bảng)
```sql
alter table snapshots enable row level security;

create policy "own snapshots" on snapshots
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Lặp lại tương tự cho projects và profiles
```

## Drift (local SQLite)

Mỗi bảng local là mirror của remote, thêm 2 cột phục vụ sync:

```dart
// database.dart (Drift table definitions)

class Snapshots extends Table {
  TextColumn get id        => text()();
  TextColumn get userId    => text()();
  TextColumn get projectId => text().nullable()();
  TextColumn get task      => text()();
  TextColumn get progress  => text().nullable()();
  TextColumn get nextStep  => text().nullable()();
  TextColumn get tags      => text().withDefault(const Constant('[]'))();
  TextColumn get links     => text().withDefault(const Constant('[]'))();
  TextColumn get status    => text().withDefault(const Constant('active'))();
  IntColumn  get createdAt => integer()();    // millis
  IntColumn  get updatedAt => integer()();    // millis — last-write-wins
  IntColumn  get resumedAt => integer().nullable()();
  BoolColumn get isSynced  => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncQueue extends Table {
  IntColumn  get id        => integer().autoIncrement()();
  TextColumn get operation => text()(); // insert | update | delete
  TextColumn get tableName => text()();
  TextColumn get rowId     => text()();
  TextColumn get payload   => text()(); // JSON
  IntColumn  get createdAt => integer()();
}
```

## Computed fields (client-side)

| Field | Công thức |
|---|---|
| **Interrupt duration** | `resumed_at − created_at` |
| **Focus time hôm nay** | Tổng khoảng giữa các snapshot liên tiếp trong ngày |
| **Số interrupt** | Đếm số snapshot tạo trong ngày |
| **Avg interrupt** | Tổng interrupt duration / số lần |
