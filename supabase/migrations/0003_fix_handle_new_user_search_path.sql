-- Fix: handle_new_user() is SECURITY DEFINER but was created without a
-- search_path. When Supabase Auth (the supabase_auth_admin role, which runs with
-- a restricted search_path) fires the on_auth_user_created trigger during signup,
-- the unqualified `insert into profiles` could not resolve the table, so the
-- trigger raised and Auth returned "Database error saving new user" on
-- /callback. The OAuth provider had already authenticated the user, but no
-- session was ever issued — sign-in appeared to "succeed" yet the app stayed
-- signed out (no profile, no sync).
--
-- Pinning search_path = public makes the unqualified reference resolve. Recreated
-- with create-or-replace so fresh environments get the corrected definition too.
create or replace function handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into profiles (id, display_name, locale)
  values (new.id, new.raw_user_meta_data->>'full_name', 'en');
  return new;
end;
$$;
