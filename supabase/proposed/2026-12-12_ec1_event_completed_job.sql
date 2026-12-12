-- ============================================================================
-- EC1 - Daily job: mark registrations of finished events as completed
-- Date: 2026-12-12   Status: PROPOSED (not applied; user applies in SQL editor)
-- ============================================================================
-- PURPOSE
--   User decision 2026-12-12: once an event's end date has passed, set
--   event_registrations."isEventCompleted" = true for ALL registrations of that
--   event, whatever their status. The driver home / registered-events lists read
--   only rows with isEventCompleted = false (lib/backend/supabase/driver_entries.dart:36).
--
-- MEASURED 2026-12-12 (read-only)
--   * events."eventEndDate" is date, nullable, but 0 of 20 events have NULL.
--   * event_registrations.event_id (uuid NOT NULL) = events.event_uid. 0 orphans.
--   * event_registrations."isEventCompleted" boolean NOT NULL default false.
--   * Stale rows right now (end date < today IST, flag false): 0 events, 0 rows
--     (someone already backfilled). So the first run is expected to change 0 rows;
--     it will still catch every future event after its end date.
--   * 4 rows already true for an event ending 2027-05-08 (event_status Upcoming):
--     this job never sets true -> false, so they stay as they are.
--   * event_status: Completed 17, Upcoming 3. All 17 past events are Completed.
--   * event_categories."isEventCompleted": nullable, default false, 0 NULL, 0 true,
--     67 of 84 rows stale (event ended). Not touched (user 2026-12-12).
--   * Triggers on event_registrations: stamp_times (only touches approved_at if it
--     changed - harmless), trg_entry_number_sync (UPDATE OF entry_number - not fired),
--     trg_seed_race_results_on_approval (UPDATE OF status - not fired). The
--     block_when_event_completed lock trigger is NOT on event_registrations.
--   * pg_cron 1.6.4 is available, NOT installed. pg_net not needed.
--
-- DESIGN
--   * Function public.mark_finished_event_registrations_completed(): SECURITY
--     INVOKER, fixed search_path, EXECUTE revoked from PUBLIC/anon/authenticated
--     (no new open RPC). pg_cron runs it as the job owner (postgres).
--   * Idempotent: "isEventCompleted" IS DISTINCT FROM true; never sets false.
--   * "Finished" = eventEndDate < current date in Asia/Kolkata (the end date itself
--     still counts as running). Grace days: change v_grace_days below (default 0).
--   * Schedule: pg_cron uses UTC. 19:00 UTC = 00:30 IST next day.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 0. PREVIEW (counts only; run BEFORE applying; changes nothing)
-- ---------------------------------------------------------------------------
-- select count(distinct e.event_uid) as events_to_complete,
--        count(*)                    as rows_to_change
-- from public.events e
-- join public.event_registrations r on r.event_id = e.event_uid
-- where e."eventEndDate" < (now() at time zone 'Asia/Kolkata')::date
--   and r."isEventCompleted" is distinct from true;
--
-- by status:
-- select r.status, count(*) from public.events e
-- join public.event_registrations r on r.event_id = e.event_uid
-- where e."eventEndDate" < (now() at time zone 'Asia/Kolkata')::date
--   and r."isEventCompleted" is distinct from true
-- group by r.status order by 2 desc;

-- ---------------------------------------------------------------------------
-- 1. FORWARD
-- ---------------------------------------------------------------------------
create extension if not exists pg_cron;   -- Supabase: installs into schema "cron"

create or replace function public.mark_finished_event_registrations_completed()
returns integer
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_grace_days integer := 0;  -- user 2026-12-12: complete the day after eventEndDate
  v_today      date    := (now() at time zone 'Asia/Kolkata')::date;
  v_rows       integer;
begin
  update public.event_registrations r
     set "isEventCompleted" = true
    from public.events e
   where e.event_uid = r.event_id
     and e."eventEndDate" is not null
     and e."eventEndDate" < v_today - v_grace_days
     and r."isEventCompleted" is distinct from true;
  get diagnostics v_rows = row_count;

  -- By user decision 2026-12-12 this job touches ONLY event_registrations.
  -- It does not touch event_categories."isEventCompleted" or events.event_status
  -- (setting event_status = 'Completed' would lock race_logs, race_incidents and
  -- race_cases via trigger block_when_event_completed).

  return v_rows;
end;
$$;

revoke all on function public.mark_finished_event_registrations_completed() from public, anon, authenticated;

-- Daily 19:00 UTC = 00:30 IST. Re-running this line with the same name replaces the job.
select cron.schedule(
  'ec1-mark-finished-events-completed',
  '0 19 * * *',
  $$select public.mark_finished_event_registrations_completed();$$
);

-- ---------------------------------------------------------------------------
-- 2. VERIFY
-- ---------------------------------------------------------------------------
-- select jobid, jobname, schedule, command, active from cron.job
--  where jobname = 'ec1-mark-finished-events-completed';
-- Manual dry run is NOT read-only (it updates). To test as the owner once:
--   select public.mark_finished_event_registrations_completed();   -- returns rows changed
-- Afterwards the preview query in section 0 must return 0 rows.
-- Execute rights (anon/authenticated must be false):
-- select has_function_privilege('anon','public.mark_finished_event_registrations_completed()','execute'),
--        has_function_privilege('authenticated','public.mark_finished_event_registrations_completed()','execute');
-- Job history (next day):
-- select status, return_message, start_time from cron.job_run_details
--  where jobid = (select jobid from cron.job where jobname='ec1-mark-finished-events-completed')
--  order by start_time desc limit 5;

-- ---------------------------------------------------------------------------
-- 3. IMPACT
-- ---------------------------------------------------------------------------
-- App: driver home (user_home_page, approved only) and registered-events list
--   (user_events_list_page) drop finished events the day after the end date.
--   Both load through loadDriverEntries (driver_entries.dart). No other lib/ code
--   reads the flag. Results/history/scrutineer screens do not filter on it.
-- Organiser web app: UNKNOWN whether it reads/sets event_registrations."isEventCompleted".
--   If it lists registrations filtered on false, finished events vanish there too.
--   Ask the user. Idempotent job never sets true -> false, so it will not fight
--   an organiser re-opening a row, but the next daily run WILL set it true again.
-- DB: one UPDATE per day, touches only rows that need it; no locks of note.
