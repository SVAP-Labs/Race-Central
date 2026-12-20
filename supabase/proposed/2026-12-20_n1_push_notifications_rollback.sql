-- ============================================================================
-- N1 - Push notifications: ROLLBACK of 2026-12-20_n1_push_notifications.sql
-- Stops all notification triggers and removes the device token table.
-- No existing data is touched (device_tokens only holds phone tokens).
-- ============================================================================

drop trigger if exists race_notify_n01_notice on public.event_noticeboard;
drop trigger if exists race_notify_n02_approved on public.event_registrations;
drop trigger if exists race_notify_n03_n04_vehicle on public.kart_scrutiny_check;
drop trigger if exists race_notify_n03_n04_driver on public.driver_scrutiny;

drop function if exists race_notify.on_scrutiny_save();
drop function if exists race_notify.on_registration_approved();
drop function if exists race_notify.on_notice_insert();
drop function if exists race_notify.post(jsonb);
drop schema if exists race_notify;

-- To only PAUSE notifications, stop after the triggers above and keep the table.
drop table if exists public.device_tokens;

-- Left in place on purpose (remove by hand only if nothing else uses them):
--   * extension pg_net:  drop extension if exists pg_net;
--   * Vault secret:      delete from vault.secrets where name = 'race_notify_secret';
--   * Edge Functions:    supabase functions delete send-push / register-device

-- Verify (expect 0 rows, then null):
-- select trigger_name from information_schema.triggers where trigger_name like 'race_notify_%';
-- select to_regclass('public.device_tokens');
