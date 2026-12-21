-- Account backup — one-time Supabase setup.
--
-- Backup and restore, not sync (ADR-8, amended 2026-12-21: one phone per
-- account). One row per account holds the latest backup and the one before
-- it; restoring replaces the data on the phone.
--
-- Run once, in the Supabase dashboard: SQL Editor -> New query -> paste ->
-- Run. Safe to re-run; every statement is idempotent.
--
-- Until this exists, the app degrades rather than breaking: Settings shows
-- "Backup isn't set up on the server yet" instead of an error.

create table if not exists public.backups (
  user_id           uuid        primary key
                    references auth.users (id) on delete cascade,

  -- The ADR-7 export envelope: gzipped, then base64 encoded, by the client
  -- before upload. A year of hard training is ~1.4MB of JSON and ~40KB
  -- compressed, so this stays small enough to back up on mobile data.
  payload           text        not null,

  -- Denormalised so the "last backup" line in Settings can be shown
  -- without downloading the payload itself.
  size_bytes        integer     not null default 0,
  app_version       text        not null default 'unknown',

  -- A restore into a different database schema is refused by the client,
  -- so store what this backup was written against and surface it early.
  db_schema_version integer     not null default 0,

  updated_at        timestamptz not null default now()
);

-- Caps what one account can store. Sign-up is open and the anon key ships
-- in the APK, so without this anyone can create accounts and fill the
-- project's storage with arbitrarily large rows. 5 MiB of encoded payload is
-- decades of training (~40KB compressed per year). The app checks the same
-- number (`kMaxBackupPayloadBytes` in cloud_backup_service.dart) so an
-- oversized backup fails before upload; this constraint is the real limit.
-- Change both together. The payload is base64, so its octets are its chars.
alter table public.backups
  drop constraint if exists backups_payload_size;
alter table public.backups
  add constraint backups_payload_size
  check (octet_length(payload) <= 5242880);

-- Row-level security is the only thing standing between one tester's
-- training log and another's: the anon key is public by design and ships
-- inside the APK, so without this every user could read every backup.
alter table public.backups enable row level security;

-- Single FOR ALL policy rather than four. The rule is genuinely the same
-- in every direction — you may touch your own row and no other — and
-- splitting it into select/insert/update/delete invites them to drift
-- apart. USING covers reads and the pre-image of writes; WITH CHECK covers
-- the post-image, which is what stops a user rewriting user_id to somebody
-- else's id on the way in.
drop policy if exists "Users manage their own backup" on public.backups;
create policy "Users manage their own backup"
  on public.backups
  for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Defence in depth, added 2026-11-30 after a security review. Supabase grants
-- the `anon` role (a signed-out client, which anyone with the APK can be)
-- table privileges on `public` by default. The policy above is only for
-- `authenticated`, so RLS already refuses every anon request; revoking the
-- grant means a future policy written too broadly ("to public") still could
-- not expose backups to signed-out clients.
revoke all on table public.backups from anon;

-- Account deletion is intentionally server-side. The mobile app only holds the
-- public anon key, which must never be granted permission to delete rows from
-- auth.users directly. The function runs as its owner, but remains scoped to
-- the caller's auth.uid() and cannot be invoked by anonymous clients.
--
-- `search_path = ''` means every name inside must be schema-qualified (they
-- are). A security-definer function that resolves names through a search
-- path can be tricked into calling an attacker's same-named object instead;
-- an empty path removes that option entirely. Supabase's database linter
-- flags anything else.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.backups where user_id = auth.uid();
  delete from auth.users where id = auth.uid();
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- The backup before the latest (added 2026-12-21). Each new backup used to
-- overwrite the only copy, so backing up a damaged or emptied phone lost the
-- last good one. The trigger below moves the stored backup into these
-- columns in the same statement that writes the new one, so it cannot be
-- skipped or half-done, and clients need no change: apps that predate it
-- keep writing as before. Apps from 1.0.13 read these columns when they
-- exist and offer "the one before it" in Restore; without them they behave
-- as before.
alter table public.backups add column if not exists previous_payload text;
alter table public.backups add column if not exists previous_size_bytes integer;
alter table public.backups add column if not exists previous_app_version text;
alter table public.backups
  add column if not exists previous_db_schema_version integer;
alter table public.backups
  add column if not exists previous_updated_at timestamptz;

-- The same 5 MiB cap as the latest one, so the row stays bounded.
alter table public.backups
  drop constraint if exists backups_previous_payload_size;
alter table public.backups
  add constraint backups_previous_payload_size
  check (previous_payload is null or octet_length(previous_payload) <= 5242880);

-- Security invoker (the default): it runs as the user writing their own row,
-- under the same row-level security. Only a changed payload moves: an
-- update that rewrites the same backup does not push the real previous one
-- out.
create or replace function public.backups_keep_previous()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.payload is distinct from old.payload then
    new.previous_payload := old.payload;
    new.previous_size_bytes := old.size_bytes;
    new.previous_app_version := old.app_version;
    new.previous_db_schema_version := old.db_schema_version;
    new.previous_updated_at := old.updated_at;
  else
    -- A client cannot set the previous backup itself.
    new.previous_payload := old.previous_payload;
    new.previous_size_bytes := old.previous_size_bytes;
    new.previous_app_version := old.previous_app_version;
    new.previous_db_schema_version := old.previous_db_schema_version;
    new.previous_updated_at := old.previous_updated_at;
  end if;
  return new;
end;
$$;

drop trigger if exists backups_keep_previous on public.backups;
create trigger backups_keep_previous
  before update on public.backups
  for each row execute function public.backups_keep_previous();

-- The statements above are DDL, so a successful run reports
-- "Success. No rows returned". That is what you want, but it looks
-- identical to a no-op — run this to actually confirm the table exists and
-- RLS is switched on. Expect one row showing rowsecurity = true, and one
-- policy row. The third query should return no rows (anon has no grant).
--
--   select tablename, rowsecurity
--     from pg_tables
--    where schemaname = 'public' and tablename = 'backups';
--
--   select policyname, cmd, roles
--     from pg_policies
--    where schemaname = 'public' and tablename = 'backups';
--
--   select privilege_type
--     from information_schema.role_table_grants
--    where table_schema = 'public' and table_name = 'backups'
--      and grantee = 'anon';
--
-- Once testers start backing up, this lists what is stored. Run it as the
-- dashboard owner; a signed-in user would only ever see their own row.
--
--   select user_id, size_bytes, app_version, db_schema_version, updated_at,
--          previous_updated_at
--     from public.backups order by updated_at desc;
--
-- And that the trigger is in place (expect one row):
--
--   select tgname from pg_trigger where tgname = 'backups_keep_previous';
