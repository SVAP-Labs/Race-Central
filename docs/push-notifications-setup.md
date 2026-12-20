# Push notifications: go-live setup

**Who does this:** the project owner (needs Google Cloud, Supabase, Apple Developer and the Mac).
**Time:** about 1–2 hours, plus store review.
**Last updated:** 2026-12-20

What is sent and when: [push-notifications.md](push-notifications.md). How it works: the
[README workflow diagram](../README.md#push-notifications-workflow).

> **Safe order.** Every step below can be done before the app release. Until drivers install the new app
> version, no phone is registered, so nothing is sent to anyone. Do the steps **in order**.

> **Never put in git:** the service-account JSON key, the shared secret, the Apple `.p8` key.

---

## Step 1: Make a shared secret (2 min)

A long random password that lets the database prove to the `send-push` function that a call is genuine.

In **PowerShell** on Windows:

```powershell
$b = New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); -join ($b | ForEach-Object { $_.ToString('x2') })
```

It prints 64 letters and numbers. Keep it in your password manager as **RACE_NOTIFY_SECRET**. You will paste it
in **two** places (step 3 and step 5).

---

## Step 2: Google service account for sending (10 min, free)

This is the login the `send-push` function uses to hand messages to Firebase Cloud Messaging.

1. Open <https://console.cloud.google.com> and pick the project **race-control-01-2026** (top bar).
2. **Check the messaging API is on:** menu ☰ → **APIs & Services → Library** → search
   **Firebase Cloud Messaging API** → open it. If it shows **Enable**, click it. If it shows **Manage**, it's
   already on.
3. Menu ☰ → **IAM & Admin → Service Accounts** → **+ Create service account**.
   - Name: `race-central-push` → **Create and continue**.
   - Role: search and pick **Firebase Cloud Messaging API Admin**. Add **only this one** role. → **Continue** →
     **Done**.
4. Click the new account → **Keys** tab → **Add key → Create new key → JSON → Create**. A `.json` file
   downloads.
5. Keep that file **outside the project folder** (e.g. your Downloads). You'll paste its contents in step 3,
   then you can delete it. If it is ever lost or leaked: delete the key on the same Keys tab and make a new one.

---

## Step 3: Put the two secrets into Supabase (5 min)

Use the **dashboard** (the command line mangles the JSON's quotes on Windows).

1. Open <https://supabase.com/dashboard> → project **RaceControl_26**.
2. Left menu **Edge Functions → Secrets** (or **Project Settings → Edge Functions**).
3. **Add new secret**:
   - Name `RACE_NOTIFY_SECRET` → value: the secret from step 1.
   - Name `FCM_SERVICE_ACCOUNT` → value: open the JSON file from step 2 in Notepad, **select all, copy,
     paste** the whole text (starts with `{` and ends with `}`).
4. **Save**. `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are already there automatically; don't touch them.

---

## Step 4: Deploy the two Edge Functions (10 min)

These are the `.ts` files in `supabase/functions/`: code that runs on Supabase's servers, not in the app.

In a terminal **in the project folder** (`Race-Central`):

```powershell
npx supabase login
```

A browser opens. Log in and approve. Then:

```powershell
npx supabase functions deploy register-device --no-verify-jwt --use-api --project-ref rapbhkvgkjmcmlbamwlz
npx supabase functions deploy send-push --no-verify-jwt --use-api --project-ref rapbhkvgkjmcmlbamwlz
```

- `--no-verify-jwt` is required: drivers are logged in with Firebase, not Supabase. `register-device` checks the
  Firebase login itself, and `send-push` checks the secret.
- `--use-api` builds the function on Supabase's side, so you don't need Docker.
- If it asks for a `config.toml`, run `npx supabase init` once (answer **No** to the VS Code / IntelliJ questions)
  and repeat the two deploy lines.

**Check:** dashboard → **Edge Functions** shows both, and each one's details show **Verify JWT: off**.

**Smoke test** (PowerShell). Both answers prove the functions run and refuse strangers:

```powershell
# expect: 401 Unauthorized (no secret)
Invoke-WebRequest -Method POST -Uri https://rapbhkvgkjmcmlbamwlz.supabase.co/functions/v1/send-push -Body '{}' -ContentType 'application/json'

# expect: {"sent":0,"skipped":true} (right secret, nobody to send to)
Invoke-RestMethod -Method POST -Uri https://rapbhkvgkjmcmlbamwlz.supabase.co/functions/v1/send-push -Headers @{ 'x-race-notify-secret' = '<SECRET FROM STEP 1>' } -Body '{"type":"N-02","driver_ids":[]}' -ContentType 'application/json'

# expect: 401 Not logged in
Invoke-WebRequest -Method POST -Uri https://rapbhkvgkjmcmlbamwlz.supabase.co/functions/v1/register-device -Body '{}' -ContentType 'application/json'
```

(`Invoke-WebRequest` shows a 401 as a red error. That error **is** the expected result.)

---

## Step 5: Database: secret, table and triggers (10 min)

Dashboard → **SQL Editor** → **New query**.

1. **Vault secret.** Run this once, with the **same** secret as step 1:
   ```sql
   select vault.create_secret('<SECRET FROM STEP 1>', 'race_notify_secret');
   ```
2. **Forward script.** Open `supabase/proposed/2026-12-20_n1_push_notifications.sql`, copy the **whole file**,
   paste it in a new query, **Run**. Comment lines are ignored. It installs `pg_net` and creates the locked
   `device_tokens` table, the `race_notify` functions and 4 triggers. It changes no existing data.
3. **Verify.** Run each query from section **2. VERIFY** of that file (remove the leading `-- `):
   - 4 rows named `race_notify_…`
   - the privilege check returns **false, false, false**

**If anything goes wrong:** run `supabase/proposed/2026-12-20_n1_push_notifications_rollback.sql`. It removes
everything this step added.

> From this moment, real actions on **live** events trigger notifications, but only drivers with the **new app
> version** receive them. That's expected go-live behaviour.

---

## Step 6: Apple push key (15 min, once)

Without this, iPhones receive nothing (Android works without it).

1. <https://developer.apple.com/account> → **Certificates, Identifiers & Profiles → Keys → +**.
2. Name `Race Central Push`, tick **Apple Push Notifications service (APNs)** → **Continue → Register**.
3. **Download** the `.p8` file. Apple lets you download it **only once**, so store it safely. Note the
   **Key ID** shown on that page.
4. Your **Team ID**: top-right of the developer site, or **Membership details**.
5. Firebase console → project **race-control-01-2026** → ⚙ **Project settings → Cloud Messaging** →
   **Apple app configuration** → your iOS app → **APNs Authentication Key → Upload**: pick the `.p8`, enter
   Key ID and Team ID → **Upload**.

---

## Step 7: Xcode capabilities on the Mac (10 min, once)

Detailed hand-off checklist for the Mac (also for Claude Code there):
[mac-tasks-ios-push.md](mac-tasks-ios-push.md).

```bash
git pull                      # branch migration_to_flutter
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace
```

In Xcode:
1. Left panel: click **Runner** (blue icon) → target **Runner** → tab **Signing & Capabilities**.
2. **+ Capability** → **Push Notifications**.
3. **+ Capability** → **Background Modes** → tick **Remote notifications**.
4. Xcode updates `Runner.entitlements`, `project.pbxproj` and `Info.plist`. **Commit and push those
   changes** from the Mac so Windows stays in step.

With automatic signing, Xcode also switches push on for the App ID. If it shows a signing error, open
**Signing** in the same tab and pick your team again.

---

## Step 8: Privacy policy (before submitting)

`docs/store/privacy-policy.md` already covers notifications (updated 2026-12-20): what is sent, the device
token, Google / Apple as delivery services, turning them off, and removal on logout / account delete.
**Publish the updated text at the public privacy-policy URL** (the one entered in Play Console and App Store
Connect) **before** submitting, and set its "Last updated" date.

In **App Store Connect → App Privacy** and Play Console **Data safety**, push tokens used only for the app's own
notifications usually need no new data type. Re-read both questionnaires once when submitting this version.

---

## Step 9: Build the release

1. `pubspec.yaml`: set the version from the release checklist (e.g. `1.0.5+15`).
2. Android: `flutter build appbundle` → upload to Play Console (internal testing first).
3. iOS: Xcode → **Product → Archive** → upload → TestFlight.

---

## Step 10: Test in production with the TEST logins and the TEST event

> Use only the test driver / test scrutineer logins and the **test event**. Don't post notices or approve
> entries on **live** events while testing: real drivers would get them.

| # | Do this | Expect |
|---|---|---|
| 1 | Install the new build (TestFlight / internal testing). Log in as the **test driver**, open Race Day | "Get race updates" dialog → **Allow** → system prompt → **Allow** |
| 2 | SQL editor: `select platform, count(*) from public.device_tokens group by platform;` | 1 row for your phone's platform |
| 3 | Organiser app: approve the test driver's entry on the test event | 🔔 **Entry approved** |
| 4 | Organiser app: post a notice on the test event | 🔔 **New notice · {event}**. Tap → Noticeboard opens |
| 5 | Scrutineer test login: vehicle scrutiny of the test driver, type remarks, **Scrutiny OK off**, Save | 🔔 **Scrutineer remarks · Vehicle** |
| 6 | Same form: **Scrutiny OK on** + comments + signature, Save | 🔔 **Vehicle scrutiny OK** (no remarks notification) |
| 7 | Driver scrutiny of the same driver: **Scrutiny OK**, Save | 🔔 **Scrutiny complete** |
| 8 | Save the same form again without changes | Nothing |
| 9 | Keep the app **open** and repeat step 5 with new remarks | In-app message at the bottom instead of a system banner |
| 10 | Log out, then repeat step 2 | Your phone's row is gone |

**If a notification doesn't arrive:**
- **Database → did the trigger call out?** SQL:
  `select status_code, content::text, created from net._http_response order by created desc limit 5;`
  - `200` with `{"sent":1,...}` → sent. If the phone shows nothing, check its notification settings or the
    Apple key (step 6).
  - `200` with `"sent":0` → no registered phone for that driver (step 2 of the test).
  - `401` → the secrets in step 3 and step 5 differ.
  - no rows → the trigger didn't fire. Check step 5's verify queries.
- **Edge Function logs:** dashboard → Edge Functions → `send-push` / `register-device` → **Logs**.
- **Stop everything at once:** run the rollback script (step 5). The app keeps working normally.
