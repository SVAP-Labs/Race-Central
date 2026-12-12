-- ============================================================================
-- EC1 ROLLBACK - removes the daily job and function. Run only if needed.
-- ============================================================================
-- 1. Stop the job (safe if it does not exist).
select cron.unschedule(jobid) from cron.job where jobname = 'ec1-mark-finished-events-completed';

-- 2. Drop the function.
drop function if exists public.mark_finished_event_registrations_completed();

-- 3. pg_cron is intentionally NOT dropped (other jobs may use it; dropping removes
--    cron.job_run_details history). If nothing else uses it and you want it gone:
-- drop extension pg_cron;

-- FLAG VALUES ARE NOT REVERTED.
--   After the job ran, "isEventCompleted" = true cannot be told apart from rows that
--   were already true before (e.g. set by hand or by the organiser app); no
--   per-row record of what the job changed is kept. A blanket "set false" would
--   bring finished events back onto driver home pages and re-trigger the
--   2026-12-11 crash. If a revert of one event is ever needed, do it by hand:
-- update public.event_registrations set "isEventCompleted" = false
--  where event_id = '<event_uid>';
