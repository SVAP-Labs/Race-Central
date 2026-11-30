# App Review & testing demo setup (permanent)

Apple reviews **every** update, so the demo logins and demo event stay in production for good. The
same setup is used for our own testing against production (task E5). Real users never see the demo
event, because only **tester accounts** do.

## How it works
- A login is a tester when its Firestore `users/{uid}` doc has `is_tester = true` (boolean).
- The demo organiser is set in the Firestore `app_version` doc (the force-update doc) as
  `demo_organiser_id` = that organiser's id (string).
- Tester Drivers see all public events **plus** the demo organiser's non-public events.
- Tester Scrutineers linked to the demo organiser (role `scrutiny`) also see its non-public events.
- Other organisers' unpublished events are never shown, not even to testers.
- No flag or no setting: the app behaves exactly as for everyone else. The app never writes these
  two fields. Profile saves keep `is_tester` (they only update fields).

## One-time setup
1. **Organiser web app:** create the organiser "Race Central Demo".
2. **Organiser web app:** create "Race Central Demo Event", **not public**, dates well ahead
   (e.g. December next year), with categories whose category type is set (e.g. one touring, one
   karting). Registration open.
3. **Firebase console → Firestore → `app_version` → the existing doc:** add field
   `demo_organiser_id` (string) = the demo organiser's id (Supabase `organisers.id`).
4. **App:** create 3 logins and fill each first-time profile:
   - Demo Driver
   - Demo Scrutineer
   - Delete-test Driver (for Apple to delete)
5. **Firebase console → Firestore → `users` → doc of Demo Driver and Demo Scrutineer:** add
   `is_tester` (boolean) = `true`. On Demo Scrutineer also set `role` = `Scruitneer` (spelled as is).
6. **Organiser web app:** link Demo Scrutineer to the **demo organiser only**, role `scrutiny`.
7. **App:** Demo Driver registers for the demo event; **approve** the entry in the organiser app.
8. Keep the 3 logins in the password manager. Never in the repo.

For your own testing, give your test logins `is_tester = true` too.

## Before every App Store submission (about 5 minutes)
1. Log in with all 3 logins. If the Delete-test account was deleted, create it again (no setup).
2. Demo Driver and Demo Scrutineer see the demo event; a normal account does **not**.
3. The demo entry is still approved. If the reviewer approved scrutiny, the driver side is locked;
   that's fine.
4. Paste the notes from `app-review-notes.md` (section B) into App Review Information.

## Yearly
Move the demo event's dates forward before they pass.

## If a main demo login was deleted
A new login has a new user id: create it, set `is_tester` (and `role` for the Scrutineer), re-link
the Scrutineer to the demo organiser, and re-register / re-approve the demo entry.
