-- ============================================================================
-- N2 - Notification history: ROLLBACK of 2026-12-25_n2_user_notifications.sql
-- WARNING: dropping the table DELETES the whole notification history. Export it
-- first if it matters:  select * from public.user_notifications;
-- Pushes keep working without the table (send-push only logs an error).
-- ============================================================================

drop table if exists public.user_notifications;

-- Edge Functions (terminal, project folder):
--   npx supabase functions delete my-notifications --project-ref rapbhkvgkjmcmlbamwlz
--   send-push: redeploy the version before N2 from git (optional).

-- Verify (expect null):
-- select to_regclass('public.user_notifications');
