# Push notifications: what we send and when

**Owner:** Race Central app team · **Last updated:** 2026-12-25 · **Status:** being built (nothing is sent yet)

This is the single list of every push notification the Race Central app sends. Any new notification, or a
change to wording, recipients or trigger, is made **here first** and agreed before the code changes.

---

## 1. Notification catalogue

| ID | Activity | Who gets it | Title | Message | Tap opens | Status |
|---|---|---|---|---|---|---|
| **N-01** | New notice posted on an event's noticeboard | Every driver with an **approved** entry for that event | `New notice · {event_name}` | `{notice_title}` | Noticeboard of that event | Planned (phase 2) |
| **N-02** | Driver's entry approved by the organiser | That driver | `Entry approved` | `Your entry for {event_name} is approved. See you on Race Day!` | Race Day | Planned (phase 2) |
| **N-03a** | Vehicle scrutiny passed | That driver | `Vehicle scrutiny OK` | `#{entry_number} · {event_name}` | Race Day | Planned (phase 2) |
| **N-03b** | Driver scrutiny passed | That driver | `Driver scrutiny OK` | `#{entry_number} · {event_name}` | Race Day | Planned (phase 2) |
| **N-03c** | The second part passes while the other is already OK | That driver | `Scrutiny complete` | `Vehicle and driver scrutiny OK · #{entry_number} · {event_name}` | Race Day | Planned (phase 2) |
| **N-04a** | Scrutineer added or changed remarks on the vehicle check | That driver | `Scrutineer remarks · Vehicle` | `{remarks}` (first 120 characters) | Race Day | Planned (phase 2) |
| **N-04b** | Scrutineer added or changed remarks on the driver check | That driver | `Scrutineer remarks · Driver` | `{remarks}` (first 120 characters) | Race Day | Planned (phase 2) |

`{...}` are filled in from the database at send time. If a value is missing, it is left out; nothing is invented.

**Not sent (decided 2026-12-20):**
- Nothing to scrutineers.
- Results published, timetable/session reminders, steward cases. These are possible later additions.
- Web browsers. The app only sends to Android and iPhone for now.

---

## 2. Trigger points (technical)

Notifications are sent **by the server when the database changes**, not by the app screen. So a change made
in the **organiser web app** sends the same notification as one made in this app.

Everything runs in **Supabase**; Firebase is only the delivery service (Cloud Messaging). Flow (diagram in the
[README](../README.md#push-notifications-workflow)): Supabase table change → database trigger (schema
`race_notify`, async HTTPS call via `pg_net`) → Supabase Edge Function `send-push` (protected by a shared
secret) → reads the drivers' phones from `device_tokens` → Firebase Cloud Messaging → phone. Dead device
tokens are deleted automatically.

Code: triggers + table `supabase/proposed/2026-12-20_n1_push_notifications.sql` (+ rollback) · Edge Functions
`supabase/functions/send-push/`, `supabase/functions/register-device/` · wording
`supabase/functions/_shared/push_core.ts` · app `lib/backend/push/push_notifications.dart`.

| ID | Table (Supabase) | Change | Condition: send only when… | Recipients found by |
|---|---|---|---|---|
| N-01 | `event_noticeboard` | INSERT | always (one per new notice) | `event_registrations` where `event_id` = notice's `event_id` and `status = 'approved'` → each `driver_id` |
| N-02 | `event_registrations` | UPDATE | `status` changes **to** `'approved'` from any other value | the row's `driver_id` |
| N-03a / N-04a | `kart_scrutiny_check` (vehicle) | UPDATE by a scrutineer save (`scrutinised_at` changes) | **N-03a:** `passed` changes to `true` (N-03c instead if the registration's `driverOK` is already `true`) · **else N-04a:** not passed, `remarks` not empty **and** changed | `registration_id` → `event_registrations.driver_id` |
| N-03b / N-04b | `driver_scrutiny` (driver) | same | **N-03b:** `passed` changes to `true` (N-03c instead if `kartOK` is already `true`) · **else N-04b:** as N-04a | same |

Why the scrutiny tables and not `event_registrations.kartOK/driverOK`: every scrutineer save writes `passed`,
`remarks` and `scrutinised_at` in **one** update of the scrutiny row (the registration flags follow in separate
updates), so one save gives exactly one decision. Driver submits never change `scrutinised_at`, so they never
notify.

**Rules that avoid spam:**
- A notification fires only on a **change** of state, never on every save. Saving a form again without
  changing the status or remarks sends nothing.
- When one save sets Scrutiny OK **and** writes remarks (the app requires comments for Scrutiny OK), only
  N-03 is sent, not N-04 as well. Remarks edited after the part is OK send nothing.
- Changing a status **back** (e.g. OK → not OK, approved → pending) sends nothing.

**Finding a driver's devices:** each phone a driver is logged in on is one row in Supabase
`public.device_tokens` (token, `app_user_id` = `event_registrations.driver_id`, platform). The table is locked
(RLS on, no policies): the app registers its phone through the Edge Function `register-device`, which first
verifies the driver's Firebase login and finds their `app_users` row by `firebase_uid`. Logging out or
deleting the account removes that phone.

**Message data sent with every notification** (used to open the right screen):

| Key | Values |
|---|---|
| `screen` | `noticeboard` (N-01) · `race_day` (N-02, N-03, N-04) |
| `event_id` | Supabase `events.event_uid` |
| `event_name` | event name (N-01 only, for the Noticeboard title) |
| `type` | the ID from the catalogue, e.g. `N-02` (for logs) |

---

## 3. Behaviour on the phone

- **Permission:** asked once, the first time a driver opens Race Day or Events, after a short explanation
  ("Get race updates"). After "Not now", the driver can turn it on from the Profile page, the reminder after
  submitting an entry, or the card on the Notice Board (version after 1.0.4).
- **App closed or in background:** normal system notification; tapping it opens the screen above.
- **App open:** shown as an in-app message at the bottom of the screen.
- **Android:** flag icon in brand blue in the status bar.

---

## 3a. Stored notifications (N2) — table and functions live since 2026-12-25

`send-push` stores every message in `public.user_notifications` (one row per driver) **before** sending it, so
drivers can see it in the app even with notifications off, and it stays as history.

- **Table:** locked like `device_tokens`. `batch_id` groups one message sent to many drivers; `push_status` is
  `sent` (accepted by Google, not proof it was seen), `failed`, `no_device` or `pending`; `read_at` = opened in
  the app. Rows are kept; the app lists the last 90 days.
- **Reading:** Edge Function `my-notifications` (checks the Firebase login, own rows only): `list`, `count`,
  `mark_read`.
- **In the app** (version after 1.0.4): bell with the unread count on Race Day → list. Opening a message in the
  list, or tapping the push itself, marks it as read.
- **Sending again** (later, with summons): updates the same row (`send_count` + 1, new `last_sent_at`, unread again).
- **Go live (user), in this order** (all done 2026-12-25):
  1. SQL Editor: run `supabase/proposed/2026-12-25_n2_user_notifications.sql`, then its VERIFY query.
  2. `npx supabase functions deploy send-push --no-verify-jwt --use-api --project-ref rapbhkvgkjmcmlbamwlz`
  3. `npx supabase functions deploy my-notifications --no-verify-jwt --use-api --project-ref rapbhkvgkjmcmlbamwlz`

---

## 4. Open points (to confirm before go-live)

| # | Question | Default if not decided |
|---|---|---|
| 1 | Does the organiser app ever save a notice as a draft first (e.g. `published_at` empty)? If so, N-01 should fire when it is published, not when it is inserted. | Fire on insert |
| 2 | `event_noticeboard.notice_severity` (true/false): does `true` mean urgent? If so, mark urgent notices `⚠ Urgent notice · {event_name}`. | Not used |
| 3 | ~~Are remarks written only by scrutineers?~~ Settled: N-04 fires only on scrutineer saves (`scrutinised_at` changes). | — |
| 5 | Privacy policy: also mention that sent notifications are stored (N2). | Add before the list ships |
| 4 | ~~Privacy policy should mention notifications and device tokens.~~ Done 2026-12-20 (`docs/store/privacy-policy.md`); publish the updated page before the release. | — |

---

## 5. How to change this list

1. Add or edit the row in sections 1 and 2 (new ID, never reuse an old one) and bump **Last updated**.
2. Get the user's OK on wording, recipients and trigger.
3. Then change the code: wording in `supabase/functions/_shared/push_core.ts` (+ its tests), trigger SQL
   (`supabase/proposed/`, applied by the user), and the app's tap handling
   (`lib/backend/push/push_notifications.dart`) if a new screen is opened.
4. Set the **Status** column: Planned → Live (with the date and app version).

## Change history

| Date | Change |
|---|---|
| 2026-12-20 | First version: N-01 to N-04 agreed (drivers only, notices to approved entries). |
| 2026-12-20 | N-03/N-04 triggered from the scrutiny tables; N-03c = second part OK while the other is already OK. |
| 2026-12-20 | Moved to the Supabase design: tokens in `device_tokens`, Edge Functions `register-device` + `send-push`; no Firebase rules, index or Cloud Function. |
| 2026-12-25 | N2: messages stored in `user_notifications` (live), read through `my-notifications`; bell + list built. |
