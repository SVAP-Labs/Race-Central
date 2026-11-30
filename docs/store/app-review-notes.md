# App Store — reply to Guideline 2.1 "Information Needed" + App Review notes

Paste section B into the reply in App Store Connect **and** into
App Store Connect → the app → App Information / version → **App Review Information → Notes**,
so future submissions have it. Fill every `[ ]` first.

---

## A. Before replying (checklist)

- [ ] New build uploaded with the latest fixes (permission texts, location removed, account deletion
      with password confirm, iPhone only, privacy manifest). Build number higher than the rejected one.
- [ ] Tested on a physical iPhone with the **latest iOS** via TestFlight (Apple reviews on device).
- [ ] Two demo accounts that work **in production**, not your personal ones:
      Driver `[email] / [password]`, Scrutineer `[email] / [password]`.
- [ ] A **test event** visible to the demo Driver, open for registration, and a demo entry already
      **approved** so the Scrutineer sees it in the scrutiny list. Don't use a live event or real drivers.
      Setup and pre-submission check: `review-demo-setup.md` (non-public demo event, tester logins).
- [ ] A spare demo Driver ("delete-test") for Apple to delete, so deleting doesn't break the main
      demo logins. Before EVERY resubmission check all three logins still work; recreate the spare
      one if Apple deleted it. If a main demo account was deleted: create a new login, set the
      Firestore `users.role` (Scrutineer), re-link it in the organiser app (role `scrutiny`), and
      re-register / re-approve the demo entry — a new login gets a new user ID and is not linked to
      the old one.
- [ ] Privacy policy live at https://ranbolt.com/RaceCentral_PrivacyPolicy (text: `privacy-policy.md`),
      and the same URL in App Store Connect → App Privacy.
- [ ] App Privacy answers match the app's privacy manifest (Name, Email, Phone, Other contact info,
      Health = blood group, Photos, Other user content, User ID, Performance data; all linked to the
      user, none used for tracking).
- [ ] Screenshots show the app **in use** (events list, registration form, scrutiny list, scrutiny
      form, results), not the login or splash screen. iPhone 6.9" (and 6.5" if asked) only.
- [ ] Screen recording made (section C) and attached to the reply.

---

## B. Text to paste (reply + Notes field)

**1. Screen recording**
Attached: a recording on a physical iPhone [MODEL] running iOS [LATEST VERSION]. It starts at app
launch and shows: account registration, login, the camera / photo library permission prompts,
event registration with a document upload, the scrutineer flow, and account deletion.

**2. Devices and OS tested**
- [iPhone model] — iOS [version]
- [iPhone model] — iOS [version]
- Android: [model] — Android [version] (same app on Google Play)
- Web: Chrome [version] (same app as a web app)

**3. What the app does and who it is for**
Race Central is the official event app used at motorsport events in India (karting, car racing and
motorcycle racing championships). It has two kinds of users:
- **Competitors (drivers / riders)** register for events, enter their driver and vehicle details for
  safety scrutiny, and see event information: schedule, regulations, notice board, entry lists,
  results, live timing and video.
- **Scrutineers (event officials)** check each competitor's safety equipment and vehicle at the
  event, record seal numbers and weights, approve the checks and produce scrutiny sheets (PDF/Excel)
  for the organiser.
It replaces paper entry forms and paper scrutiny sheets, so entries and safety checks are complete,
signed and available to the organiser straight away. Audience: competitors (including junior karting
drivers with their parents) and event officials.

**4. How to access the main features**
The app needs an account. Demo accounts:
- **Driver:** [email] / [password] — **please do not delete this account** (it holds the demo
  event entry).
- **Scrutineer:** [email] / [password] — **please do not delete this account**. The scrutineer role
  is assigned by the event organiser, so it can't be self-registered and can't be recreated by you.
- **To test account deletion, please use this account:** [email] / [password] — or create a new
  account on the Create Account screen and delete that one. Deletion is permanent.

Driver:
1. Log in → **Events** → open "Weekend Race 2026 - Test Event" → **Register** → fill the form (any test data;
   upload any photo when a document is asked) → Submit.
2. From the event, open Driver Scrutiny / Vehicle Scrutiny to fill the scrutiny details.
3. Event information (schedule, regulations, notice board, entry list, results, live timing) is on
   the event page.
4. Account deletion: **Profile → Delete Account → confirm** (enter the password if asked).

Scrutineer:
1. Log in → open "Weekend Race 2026 - Test Event" → **Scrutiny** list of approved entries.
2. Open **Driver Scrutiny** or **Vehicle Scrutiny** for the demo entry, tick checks (or "Check all"),
   sign, switch on "Scrutiny OK", Save.
3. The download icon on an entry creates the scrutiny sheet (PDF/Excel).

Entry fees are paid to the event organiser outside the app (bank transfer); the app only lets the
competitor upload proof of that payment. There are no in-app purchases, subscriptions or digital
goods (guideline 3.1.3(e): payment for a real-world service).

Uploaded documents and photos are private to the competitor, the event organiser and its officials.
They are not shown to other users, so there is no public user-generated content to report or block.

**5. External services used**
- Google Firebase — authentication (email/password), file storage, database, cloud functions,
  performance monitoring.
- Supabase — hosted database for event, registration, scrutiny and results data.
- Event pages may show content provided by the organiser: live timing pages (organiser's timing
  provider, opened in a web view), event video (YouTube), event banners and regulations documents.
- No payment processor, no advertising, no analytics/tracking SDKs, no AI services.

**6. Regional differences**
The app works the same in all regions. Its events currently take place in India, so event content
(events, regulations, results) is about Indian championships.

**7. Regulated industry / third-party material**
The app is not in a regulated industry (no financial, medical, gambling or government services). It
is the event app for championships whose organisers provide the event content shown in it (event
names, logos, banners, regulations and results), with their permission. [Attach a short letter or
e-mail from an organiser confirming this if available.]

---

## C. Screen recording script (one take, physical iPhone, latest iOS)

Use iOS Screen Recording (Control Centre). Keep it short (3–5 min). Start with the app **closed**.

1. Launch the app from the home screen (splash → login).
2. **Create Account** with a new e-mail → fill the first-time profile → land on Events.
3. Log out → **Log in** with the demo Driver.
4. Open the test event → event info pages (schedule, regulations, results, live timing) briefly.
5. **Register** → fill the form → at a document field tap upload → **camera permission prompt
   appears → Allow** → take a photo; then pick one from the library → **photo permission prompt →
   Allow** → Submit.
6. Open Driver Scrutiny → fill gear details → Submit.
7. Log out → log in as **Scrutineer** → test event → scrutiny list → open the demo entry → Check all
   → sign → Scrutiny OK → Save → tap the download icon → PDF opens.
8. Log out → log in with the account from step 2 → **Profile → Delete Account → confirm** (enter
   the password if asked) → "Account deleted" → back on Login.

Make sure no location or tracking prompt appears anywhere (there should be none).
