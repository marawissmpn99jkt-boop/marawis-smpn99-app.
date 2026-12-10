-- Developer-only account bans for Marawis SMPN 99.
-- This setup SQL has already been applied to the linked Supabase project.

create schema if not exists private;

create table if not exists public.account_bans (
  user_id uuid primary key references auth.users(id) on delete cascade,
  reason text not null check (char_length(trim(reason)) between 5 and 1000),
  banned_by uuid not null references auth.users(id),
  is_active boolean not null default true,
  banned_at timestamptz not null default now(),
  unbanned_at timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.account_bans enable row level security;
revoke all on public.account_bans from anon;
grant select on public.account_bans to authenticated;

drop policy if exists account_bans_read_own_or_developer on public.account_bans;
create policy account_bans_read_own_or_developer
on public.account_bans
for select
to authenticated
using (
  user_id = (select auth.uid())
  or (select auth.uid()) = 'c3ac5841-dd68-433c-a30b-8f2532a629a0'::uuid
);

create or replace function private.is_account_banned()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.account_bans b
    where b.user_id = (select auth.uid())
      and b.is_active = true
  );
$$;

revoke all on function private.is_account_banned() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.is_account_banned() to authenticated;

do $$
declare
  t record;
begin
  for t in
    select n.nspname as schema_name, c.relname as table_name
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relkind = 'r'
      and c.relrowsecurity = true
      and c.relname <> 'account_bans'
  loop
    execute format(
      'drop policy if exists account_ban_guard on %I.%I',
      t.schema_name, t.table_name
    );
    execute format(
      'create policy account_ban_guard on %I.%I as restrictive for all to authenticated using (not private.is_account_banned()) with check (not private.is_account_banned())',
      t.schema_name, t.table_name
    );
  end loop;
end
$$;
