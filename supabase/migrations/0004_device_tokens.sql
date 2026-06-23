-- Phase 7B: device tokens for push + unresumed-nudge dedup

create table if not exists device_tokens (
  token      text primary key,
  user_id    uuid not null references auth.users(id) on delete cascade,
  platform   text not null,
  updated_at timestamptz default now()
);

create index if not exists idx_device_tokens_user on device_tokens(user_id);

alter table device_tokens enable row level security;

-- A user may only see and manage their own device tokens.
drop policy if exists "own device tokens" on device_tokens;
create policy "own device tokens" on device_tokens
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Records when an "unresumed snapshot" nudge was last sent for a snapshot, so
-- the scheduled job sends at most one nudge per snapshot.
alter table snapshots add column if not exists nudged_at timestamptz;
