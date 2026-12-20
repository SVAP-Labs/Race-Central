-- ============================================================================
-- N1 - Push notifications (Supabase design): device_tokens + triggers -> send-push
-- Date: 2026-12-20   Status: PROPOSED (not applied; user applies in SQL editor)
-- ============================================================================
-- PURPOSE
--   Driver notifications agreed 2026-12-20 (docs/push-notifications.md), sent
--   whoever changes the data (this app OR the organiser app):
--     N-01  new row in event_noticeboard        -> approved drivers of that event
--     N-02  event_registrations.status -> 'approved'           -> that driver
--     N-03  scrutineer save sets passed = true on kart_scrutiny_check (vehicle)
--           or driver_scrutiny (driver)                         -> that driver
--           ("Scrutiny complete" when the other part is already OK)
--     N-04  scrutineer save changes non-empty remarks while NOT passed
--                                                              -> that driver
--   Each trigger queues one HTTPS POST (pg_net, async: the save never waits and
--   never fails because of it) to the Edge Function `send-push`, which reads
--   public.device_tokens and sends through Firebase Cloud Messaging.
--
-- MEASURED 2026-12-20 (read-only)
--   * Types: event_noticeboard.event_id uuid (nullable), notice_title text,
--     published_at timestamptz NOT NULL (27 notices, 0 without published_at ->
--     no drafts, so N-01 fires on INSERT). event_registrations: id, event_id,
--     driver_id uuid NOT NULL; status text NOT NULL; entry_number int;
--     "kartOK"/"driverOK" boolean. events.event_uid uuid, event_name text NOT NULL.
--     kart_scrutiny_check / driver_scrutiny: registration_id uuid NOT NULL,
--     passed boolean (kart NOT NULL), remarks text, scrutinised_at timestamptz.
--   * event_registrations.driver_id -> app_users(id) ON DELETE CASCADE.
--   * app_users.firebase_uid text NOT NULL, unique per user (419/419), indexed.
--   * Extensions: supabase_vault 0.3.1 installed; pg_net 0.19.5 available, NOT
--     installed (this script installs it).
--   * Existing triggers: driver_scrutiny trg_prefill_driver_gear (BEFORE INSERT);
--     event_registrations event_registrations_stamp_times (BEFORE INS/UPD),
--     trg_entry_number_sync + trg_seed_race_results_on_approval (AFTER UPDATE);
--     kart_scrutiny_check trg_prefill_vehicle_scrutiny_details (BEFORE INSERT).
--     None named race_notify_*. public.device_tokens and schema race_notify
--     do not exist yet.
--
-- WHY THE SCRUTINY TABLES (not event_registrations.kartOK/driverOK)
--   Every scrutineer save writes passed + remarks + scrutinised_at in ONE update
--   of the scrutiny row, then kartOK/driverOK and isScrutineerOK in separate
--   updates. Triggering on the scrutiny row = one decision per save: OK -> N-03
--   only; not OK + changed remarks -> N-04. Driver submits never write
--   scrutinised_at, so they never notify. The organiser app does not write
--   scrutiny rows (user 2026-12-19).
--
-- SECURITY (rule: no new open tables / RPCs)
--   * public.device_tokens: RLS ON with NO policies + privileges revoked from
--     anon/authenticated -> the public app key can't read or write it. Only the
--     Edge Functions touch it (service role). The app registers a phone through
--     `register-device`, which verifies the Firebase login first.
--   * Trigger functions live in schema race_notify (not exposed by the API),
--     SECURITY DEFINER (they read Vault and call pg_net), search_path = '',
--     EXECUTE revoked; they return `trigger`, so they can't be called as RPC.
--   * The shared secret is in Vault (step 1a), never in this file or git.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 0. PRE-CHECKS (read-only; already run 2026-12-20 - see MEASURED above)
-- ---------------------------------------------------------------------------
-- select name, installed_version from pg_available_extensions
--  where name in ('pg_net', 'supabase_vault');
-- select to_regclass('public.device_tokens') as must_be_null;

-- ---------------------------------------------------------------------------
-- 1a. SECRET (user, once; replace <...>; do NOT save the value in git)
-- ---------------------------------------------------------------------------
-- Same value as the Edge Function secret RACE_NOTIFY_SECRET:
-- select vault.create_secret('<long random secret>', 'race_notify_secret');

-- ---------------------------------------------------------------------------
-- 1b. FORWARD
-- ---------------------------------------------------------------------------
create extension if not exists pg_net;

-- One row per phone. Written only by the Edge Functions (service role).
create table if not exists public.device_tokens (
  token        text primary key,
  app_user_id  uuid not null references public.app_users(id) on delete cascade,
  platform     text not null check (platform in ('Android', 'iOS')),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index if not exists device_tokens_app_user_id_idx
  on public.device_tokens (app_user_id);
comment on table public.device_tokens is
  'Push notification device tokens (N1). Locked: RLS on, no policies; only the register-device / send-push Edge Functions (service role) use it.';

alter table public.device_tokens enable row level security;
revoke all on table public.device_tokens from public, anon, authenticated;

create schema if not exists race_notify;
revoke all on schema race_notify from public, anon, authenticated;

-- Queue one POST to send-push. Never raises: a missing secret or a pg_net
-- problem only logs a warning, the user's save goes through.
create or replace function race_notify.post(p_payload jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_secret text;
begin
  select decrypted_secret into v_secret
    from vault.decrypted_secrets where name = 'race_notify_secret';
  if coalesce(v_secret, '') = '' then
    raise warning 'race_notify: secret not set, notification skipped';
    return;
  end if;
  perform net.http_post(
    url := 'https://rapbhkvgkjmcmlbamwlz.supabase.co/functions/v1/send-push',
    body := p_payload,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-race-notify-secret', v_secret
    ),
    timeout_milliseconds := 5000
  );
exception when others then
  raise warning 'race_notify: post failed: %', sqlerrm;
end;
$$;

-- N-01: new notice -> every driver with an APPROVED entry for that event.
create or replace function race_notify.on_notice_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_driver_ids jsonb;
  v_event_name text;
begin
  if new.event_id is null then
    return null;
  end if;
  select coalesce(jsonb_agg(distinct r.driver_id), '[]'::jsonb)
    into v_driver_ids
    from public.event_registrations r
   where r.event_id = new.event_id
     and r.status = 'approved';
  if jsonb_array_length(v_driver_ids) = 0 then
    return null;
  end if;
  select e.event_name into v_event_name
    from public.events e where e.event_uid = new.event_id;
  perform race_notify.post(jsonb_build_object(
    'type', 'N-01',
    'driver_ids', v_driver_ids,
    'event_id', new.event_id,
    'event_name', v_event_name,
    'notice_title', new.notice_title
  ));
  return null;
exception when others then
  raise warning 'race_notify: N-01 failed: %', sqlerrm;
  return null;
end;
$$;

-- N-02: registration status changed TO 'approved'.
create or replace function race_notify.on_registration_approved()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_event_name text;
begin
  select e.event_name into v_event_name
    from public.events e where e.event_uid = new.event_id;
  perform race_notify.post(jsonb_build_object(
    'type', 'N-02',
    'driver_ids', jsonb_build_array(new.driver_id),
    'event_id', new.event_id,
    'event_name', v_event_name,
    'entry_number', new.entry_number
  ));
  return null;
exception when others then
  raise warning 'race_notify: N-02 failed: %', sqlerrm;
  return null;
end;
$$;

-- N-03 / N-04: scrutineer save on a scrutiny row. TG_ARGV[0] = 'vehicle'
-- (kart_scrutiny_check) or 'driver' (driver_scrutiny).
create or replace function race_notify.on_scrutiny_save()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_part       text := tg_argv[0];
  v_reg        record;
  v_event_name text;
  v_type       text;
  v_complete   boolean := false;
begin
  if new.passed is true and old.passed is distinct from true then
    v_type := 'N-03';
  elsif new.passed is distinct from true
        and coalesce(btrim(new.remarks), '') <> ''
        and new.remarks is distinct from old.remarks then
    v_type := 'N-04';
  else
    return null;
  end if;

  select r.driver_id, r.event_id, r.entry_number, r."kartOK", r."driverOK"
    into v_reg
    from public.event_registrations r
   where r.id = new.registration_id;
  if not found then
    return null;
  end if;
  -- This part's own registration flag is written AFTER this row, so only the
  -- OTHER part's flag is read: already OK -> scrutiny complete.
  if v_type = 'N-03' then
    v_complete := case when v_part = 'vehicle' then v_reg."driverOK" is true
                       else v_reg."kartOK" is true end;
  end if;
  select e.event_name into v_event_name
    from public.events e where e.event_uid = v_reg.event_id;

  perform race_notify.post(jsonb_build_object(
    'type', v_type,
    'part', v_part,
    'complete', v_complete,
    'driver_ids', jsonb_build_array(v_reg.driver_id),
    'event_id', v_reg.event_id,
    'event_name', v_event_name,
    'entry_number', v_reg.entry_number,
    'remarks', case when v_type = 'N-04' then new.remarks end
  ));
  return null;
exception when others then
  raise warning 'race_notify: % failed: %', coalesce(v_type, 'scrutiny'), sqlerrm;
  return null;
end;
$$;

revoke all on function race_notify.post(jsonb) from public, anon, authenticated;
revoke all on function race_notify.on_notice_insert() from public, anon, authenticated;
revoke all on function race_notify.on_registration_approved() from public, anon, authenticated;
revoke all on function race_notify.on_scrutiny_save() from public, anon, authenticated;

drop trigger if exists race_notify_n01_notice on public.event_noticeboard;
create trigger race_notify_n01_notice
  after insert on public.event_noticeboard
  for each row execute function race_notify.on_notice_insert();

drop trigger if exists race_notify_n02_approved on public.event_registrations;
create trigger race_notify_n02_approved
  after update of status on public.event_registrations
  for each row
  when (new.status = 'approved' and old.status is distinct from 'approved')
  execute function race_notify.on_registration_approved();

-- Fire only on scrutineer saves: they always set a new scrutinised_at.
drop trigger if exists race_notify_n03_n04_vehicle on public.kart_scrutiny_check;
create trigger race_notify_n03_n04_vehicle
  after update of scrutinised_at on public.kart_scrutiny_check
  for each row
  when (new.scrutinised_at is distinct from old.scrutinised_at)
  execute function race_notify.on_scrutiny_save('vehicle');

drop trigger if exists race_notify_n03_n04_driver on public.driver_scrutiny;
create trigger race_notify_n03_n04_driver
  after update of scrutinised_at on public.driver_scrutiny
  for each row
  when (new.scrutinised_at is distinct from old.scrutinised_at)
  execute function race_notify.on_scrutiny_save('driver');

-- ---------------------------------------------------------------------------
-- 2. VERIFY (after applying)
-- ---------------------------------------------------------------------------
-- Triggers (expect 4):
-- select event_object_table, trigger_name from information_schema.triggers
--  where trigger_name like 'race_notify_%' order by 1;
-- Locked table (all false):
-- select has_table_privilege('anon', 'public.device_tokens', 'select'),
--        has_table_privilege('authenticated', 'public.device_tokens', 'insert'),
--        has_function_privilege('anon', 'race_notify.post(jsonb)', 'execute');
-- After a driver logs in on the new app (expect rows; shows no personal data):
-- select platform, count(*) from public.device_tokens group by platform;
-- After a test action on the TEST event (200 = send-push ran; body = counts):
-- select id, status_code, content::text, created from net._http_response
--  order by created desc limit 5;

-- ---------------------------------------------------------------------------
-- 3. IMPACT
-- ---------------------------------------------------------------------------
-- Organiser web app: no code change. Its notice inserts (N-01) and approvals
--   (N-02) now queue a POST; pg_net is async, so its saves are not slowed and
--   can't fail because of this (every function swallows errors).
-- This app: scrutineer saves queue at most one POST each; driver saves none.
-- Bulk approvals in one statement queue one POST per row = one notification
--   per driver (intended).
-- Existing triggers untouched; ours are AFTER triggers that change no data.
-- app_users rows are kept on account delete (rule 4); the app unregisters the
--   phone before deleting the login, and send-push deletes dead tokens.
-- Advisor will list device_tokens under "RLS enabled, no policy" - intended.
