-- supabase/migrations/0002_projects_updated_at.sql
alter table projects
  add column if not exists updated_at timestamptz default now();

create or replace function set_projects_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists projects_set_updated_at on projects;
create trigger projects_set_updated_at
  before update on projects
  for each row execute function set_projects_updated_at();
