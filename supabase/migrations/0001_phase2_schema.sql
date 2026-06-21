-- Phase 2 schema: profiles, projects, snapshots + RLS + triggers

create table if not exists profiles (
  id               uuid primary key references auth.users(id) on delete cascade,
  display_name     text,
  is_pro           boolean default false,
  pro_expires_at   timestamptz,
  monthly_count    int default 0,
  reminder_enabled boolean default true,
  locale           text default 'en',
  created_at       timestamptz default now()
);

create table if not exists projects (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  name       text not null,
  color      text default '#534AB7',
  created_at timestamptz default now()
);

create table if not exists snapshots (
  id          uuid primary key,
  user_id     uuid not null references auth.users(id) on delete cascade,
  project_id  uuid references projects(id) on delete set null,
  task        text not null,
  progress    text,
  next_step   text,
  tags        text[] default '{}',
  links       jsonb default '[]',
  status      text default 'active',
  created_at  timestamptz default now(),
  updated_at  timestamptz default now(),
  resumed_at  timestamptz
);

create index if not exists idx_snapshots_user_updated
  on snapshots(user_id, updated_at desc);

-- RLS
alter table profiles  enable row level security;
alter table projects  enable row level security;
alter table snapshots enable row level security;

create policy "own profile" on profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);
create policy "own projects" on projects
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "own snapshots" on snapshots
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Auto-create profile on signup
create or replace function handle_new_user()
returns trigger as $$
begin
  insert into profiles (id, display_name, locale)
  values (new.id, new.raw_user_meta_data->>'full_name', 'en');
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

-- Bump updated_at on snapshot update
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists snapshots_updated_at on snapshots;
create trigger snapshots_updated_at
  before update on snapshots
  for each row execute function update_updated_at();
