-- ============================================================================
-- N2 - Notification history: public.user_notifications
-- Date: 2026-12-25   Status: APPLIED by the user 2026-12-25 (verified: locked)
-- Rollback: 2026-12-25_n2_user_notifications_rollback.sql
-- ============================================================================
-- PURPOSE
--   One row per user per message, written by the Edge Function `send-push`
--   BEFORE it sends the push. Gives drivers a notifications list (also when
--   push is off on their phone), a history of what was sent to whom, and all
--   that is needed to send the same message again later. Drivers only for now.
--
-- MEASURED 2026-12-25 (read-only)
--   * public.user_notifications does not exist. app_users.id is uuid.
--   * The 4 race_notify_* triggers are live and stay UNCHANGED.
--   * Largest event: 116 approved drivers = 116 small rows per notice.
--   * Default privileges in schema public give anon + authenticated ALL rights
--     on every new table -> the REVOKE below is essential.
--
-- SECURITY (rule: no new open tables / RPCs)
--   RLS ON with NO policies + all rights revoked from anon/authenticated, same
--   as device_tokens. Only the Edge Functions (service role) reach the table;
--   `my-notifications` checks the Firebase login and returns own rows only.
--
-- ORDER: 1) run this SQL  2) deploy send-push  3) deploy my-notifications.
--   (send-push still sends if the table is missing; it only logs an error.)
-- ============================================================================

begin;

create table public.user_notifications (
  id            uuid primary key default gen_random_uuid(),
  -- Same value for every recipient of one message (e.g. one notice).
  batch_id      uuid not null,
  app_user_id   uuid not null references public.app_users(id) on delete cascade,
  -- Catalogue ID, docs/push-notifications.md ('N-01' ...).
  type          text not null,
  title         text not null,
  body          text not null,
  -- No foreign key on purpose: deleting an event is never blocked or slowed.
  event_id      uuid,
  -- What a tap opens (screen, event_id, event_name): same as the push data.
  data          jsonb not null default '{}'::jsonb,
  created_at    timestamptz not null default now(),
  -- Sending again (later step) updates this row: send_count + 1, last_sent_at
  -- = now(), read_at = null.
  last_sent_at  timestamptz not null default now(),
  send_count    integer not null default 1 check (send_count >= 1),
  -- sent = accepted by Google for at least one phone (not proof it was seen);
  -- no_device = no phone registered; pending = result not recorded.
  push_status   text not null default 'pending'
                check (push_status in ('pending', 'sent', 'failed', 'no_device')),
  -- Opened in the app; null = unread.
  read_at       timestamptz,
  unique (batch_id, app_user_id)
);

-- The driver's list, newest first (also used for the unread count).
create index user_notifications_user_sent_idx
  on public.user_notifications (app_user_id, last_sent_at desc);

comment on table public.user_notifications is
  'Notification history (N2), one row per user per message. Locked: RLS on, no policies; only the send-push / my-notifications Edge Functions (service role) use it.';

alter table public.user_notifications enable row level security;
revoke all on table public.user_notifications from public, anon, authenticated;
grant select, insert, update, delete on table public.user_notifications to service_role;

commit;

-- ---------------------------------------------------------------------------
-- VERIFY (after applying)
-- ---------------------------------------------------------------------------
-- Locked (expect: true, 0, false, false, true):
-- select c.relrowsecurity,
--        (select count(*) from pg_policies where tablename = 'user_notifications') as policies,
--        has_table_privilege('anon', 'public.user_notifications', 'select') as anon,
--        has_table_privilege('authenticated', 'public.user_notifications', 'select') as authd,
--        has_table_privilege('service_role', 'public.user_notifications', 'insert') as service
--   from pg_class c where c.oid = 'public.user_notifications'::regclass;
-- After a test action on the TEST event (counts only, no personal data):
-- select type, push_status, count(*), count(read_at) as read
--   from public.user_notifications group by 1, 2 order by 1, 2;

-- ---------------------------------------------------------------------------
-- IMPACT
-- ---------------------------------------------------------------------------
-- Organiser web app: none. No existing table, trigger or function changes, and
--   the public app key can't see the new table.
-- app_users: rows are kept on account delete (rule 4), so history stays too. If
--   an app_users row is ever deleted by hand, its notifications go with it.
-- Existing notifications: older ones were never stored, so the list starts empty.
-- Advisor will list the table under "RLS enabled, no policy" - intended.
