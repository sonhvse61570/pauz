# 03 — Data Model

## Supabase (remote)

### `profiles` table
```sql
create table profiles (
  id             uuid primary key references auth.users(id),
  display_name   text,
  is_pro         boolean default false,        -- kept for future, not used in MVP
  pro_expires_at timestamptz,
  monthly_count  int default 0,                -- postponed (tied to monetization)
  reminder_enabled boolean default true,
  locale         text default 'en',          -- preferred language
  created_at     timestamptz default now()
);
```

### `projects` table
```sql
create table projects (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid references auth.users(id) not null,
  name       text not null,
  color      text default '#534AB7',
  created_at timestamptz default now()
);
```

### `snapshots` table (core)
```sql
create table snapshots (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid references auth.users(id) not null,
  project_id  uuid references projects(id),
  task        text not null,       -- "what I'm doing"
  progress    text,                -- "how far I've gotten"
  next_step   text,                -- "next step"
  tags        text[] default '{}',
  links       jsonb default '[]',  -- [{label, url}]
  status      text default 'active', -- active | resumed | archived
  created_at  timestamptz default now(),
  updated_at  timestamptz default now(),
  resumed_at  timestamptz          -- to calculate interrupt duration
);

create index idx_snapshots_user_created
  on snapshots(user_id, created_at desc);
```

### RLS policies (required for all tables)
```sql
alter table snapshots enable row level security;

create policy "own snapshots" on snapshots
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Repeat similarly for projects and profiles
```

## Drift (local SQLite)

Each local table mirrors the remote one, adding 2 columns for sync purposes:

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

| Field | Formula |
|---|---|
| **Interrupt duration** | `resumed_at − created_at` |
| **Focus time today** | Sum of intervals between consecutive snapshots in the day |
| **Interrupt count** | Count of snapshots created today |
| **Avg interrupt** | Total interrupt duration / count |
