-- Auto-create a profile row when a new auth.users row is inserted (Google OAuth).
--
-- This migration:
--   1. Adds profiles.email (the table previously had no email column; see 0001).
--   2. Recreates handle_new_user() to populate id, email and display_name from
--      the new auth.users row.
--   3. (Re)creates the AFTER INSERT trigger on auth.users.
--
-- Notes on correctness:
--   * SECURITY DEFINER lets the function bypass the profiles RLS policies. The
--     trigger fires as supabase_auth_admin during signup, which is not the row
--     owner, so a plain INSERT would be rejected by the "own profile" policy.
--   * `set search_path = public` is required: supabase_auth_admin runs with a
--     restricted search_path, and without this the unqualified `profiles`
--     reference fails to resolve, raising "Database error saving new user" on
--     the OAuth callback (see 0003 for the original incident).
--   * display_name is sourced from raw_user_meta_data->>'full_name', the field
--     Google populates. It may be NULL for providers that don't supply it.
--   * ON CONFLICT DO NOTHING makes the insert idempotent and prevents the
--     trigger from ever failing signup if a profile row already exists.

-- 1. Add the email column expected by handle_new_user().
alter table public.profiles
  add column if not exists email text;

-- 2. Recreate the trigger function.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, display_name, locale)
  values (
    new.id,
    new.email,
    new.raw_user_meta_data->>'full_name',
    'en'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

-- 3. (Re)create the AFTER INSERT trigger on auth.users.
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
