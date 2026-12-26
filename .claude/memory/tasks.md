# Race Central — task list

Open work only — read this first when resuming. Keep it short: one row per task (what, owner, status, next
step). Long history goes to [tasks-detail.md](tasks-detail.md) under the task's heading; finished tasks move to
[archive/tasks-done.md](archive/tasks-done.md). Status: `DECIDE` · `TODO` · `DOING` · `ON HOLD` · `WAITING` ·
`CHECK` (done in code, user checks in the app) · `DEFERRED`. Owner = agent doing the work; `qa-reviewer`
reviews every code task. Decisions: [decisions.md](decisions.md) (by topic). Last tidied 2026-12-23.

## Now — doing / waiting
| ID | What | Owner | Status | Next step | Detail |
|---|---|---|---|---|---|
| UP1 | One shared image+PDF upload component; NO functional/Supabase changes except approved ones (decisions 2026-12-23) | ui-designer + flutter-dev → qa | DOING | P1/P2 profile, J1/J2 JK, I1 IAME switched (committed 8878243); user tests them in the app. S1 engine seal ON HOLD (seal page paused by user) | [UP1](tasks-detail.md#up1), [inventory](up1-upload-inventory.md) |
| UI2 | Driver redesign (Home, Events, guest page, View Event, 3 Register sheets, opening date) | ui-designer + flutter-dev | CHECK | User tests on phone + web with test Driver; goes in the version after 1.0.4; scrutineer screens only after; organisers: better cover photos, data issues | [UI2](tasks-detail.md#ui2) |
| U3 | `AppPage` page template; all driver info pages moved onto it | ui-designer → qa | CHECK | Committed (f19fcc5); user checks in app | [U3](tasks-detail.md#u3) |
| P4 / G1 | iOS 1.0.4 (14) with G1 guest mode, submitted 2026-12-21, push off on iOS (`kIosPushEnabled = false`) | release-platform + user | WAITING (App Review) | Record the review result here | [P4-G1](tasks-detail.md#p4-g1), `docs/ios-resubmission-1.0.4.md` |
| — | Android 1.0.4 (14) with push, Google Play first (user 2026-12-23); store builds from `main` | release-platform + user | DOING | .aab built from `main` @ f19fcc5, not uploaded yet → user uploads per `docs/android-push-release-1.0.4.md` | [ANDROID-104](tasks-detail.md#android-104) |
| N1 | Push notifications (Supabase triggers → Edge Function → FCM); steps 1–6 done | main + release-platform | DOING (iOS part ON HOLD at step 7) | iOS: merge local branch `ios-push-ready` (167f50a) after the iOS 1.0.4 review → iOS 1.0.5; open: privacy policy, `notice_severity` question | [N1](tasks-detail.md#n1) |
| N1b | Turn notifications on later: Profile row, reminder after submit, Notice Board card | main | CHECK | User tests on an Android phone (refuse, then turn on from each place); version after 1.0.4 | decisions 2026-12-25 |
| N2 | Notifications list: bell + unread on Race Day, `/notifications` page; table + functions live 2026-12-25 | flutter-dev + user | CHECK | NOT TESTED yet with a real login (user tests later, 2026-12-26): post a notice on the test event, open the bell; in the version after 1.0.4; later: resend + summons (who may summon?) | `docs/push-notifications.md` §3a |
| PF1 | Profile, Edit Profile and Create Profile on the page template | ui-designer | CHECK | User checks Profile and Edit Profile as Driver and Scrutineer (back, support, log out, delete dialog; photo, date, dropdowns, save, back to Profile, Stay / Leave question) and Create Profile with a new test sign-up | decisions 2026-12-26 |
| PG | Page-by-page review (list → user picks → fix → QA → user checks) | orchestrator | DOING | Open items on done pages (JK spacing, tap targets, D12 inputs…) | [PG](tasks-detail.md#pg) |
| PG11 | Event info pages: round 1 done | flutter-dev | DOING | Later: E10, E11, E14, E18, E19, visuals E20–E22 | [PG11](tasks-detail.md#pg11) |
| TA1 | Tyre lots on the scrutineer side (built 2026-12-06) | flutter-dev | CHECK (user testing) | User tests on Android with the test event; allocation sheet ON HOLD; not on iOS | [TA1](tasks-detail.md#ta1) |
| M1-motion | Light motion system + form feedback (not the M1 manual check) | ui-designer | CHECK | APK check; DECIDE touring Submit message wording; TODO skeletons on more pages | [MOTION](tasks-detail.md#motion) |
| RL1 | Store release follow-ups (`release-checklist.md`) | release-platform + user | DOING | User items: keystore backup, privacy policy, demo data; still open Q3, Q4, Q5, touring ticks fix | [RL1](tasks-detail.md#rl1), [checklist](release-checklist.md) |
| B3 | Timestamps 5h30 late — fixed in code 2026-12-07 (QA PASS) | flutter-dev + supabase-data | CHECK | Record the release date of the fix (rows before it are 5h30 late) for the organiser team | [B3](tasks-detail.md#b3), [plan](b3-timestamp-plan.md) |

## Done in code — waiting for the user's check in the app
One line each; full history in [tasks-detail.md § CHECKS](tasks-detail.md#checks). Close (move to archive) once the user confirms.
- **2026-12-19:** registration deadline (23:59 IST); AU1 app updates (Play-installed phone + iPhone/TestFlight).
- **2026-12-13:** HI1 race history (also approve 48dp past-event tiles + icon-only link on narrow phones).
- **2026-12-06:** WS4 weighment Min Weight column (user prints a test race).
- **2026-12-05:** PG (10) MECO entry form incl. B6 (test event check-list in project-log).
- **2026-12-04:** iOS Photos permission prompt (verify on the Mac/TestFlight).
- **2026-12-03:** SC2 JK scrutiny sheets (user prints a test entry).
- **2026-11-30:** PG (9) kart U15 from dob; scrutiny form rules (Check all, signatures, lock); scrutiny list compact layout.
- **2026-11-29:** PG (8) vehicle + kart forms; SH2 hub + weighment; PR1 profile; IA1 IAME view-only.
- **2026-11-28:** PG2 auth pages visuals (on trial — user may revert).
- **2026-11-27:** R1, R6, R7, W1 — checked through M1 below.

## Waiting on the user / on hold
| ID | What | Status | Next step | Detail |
|---|---|---|---|---|
| M1 | Manual Chrome check of routing/role fixes (R1, R6, R7, W1) with test logins | TODO (user) | User runs the check-list | [M1](tasks-detail.md#m1) |
| O1 | Does the organiser web app assume every `app_users.role` is `Driver`? | TODO (user) | User asks/checks | [M1](tasks-detail.md#m1) |
| OA1 | Scrutineer home filtered by `organiser_users` role `scrutiny` (done, QA PASS) | WAITING | Organisers link the 6 scrutineers + test Scrutineer; user checks | [OA1](tasks-detail.md#oa1) |
| E5 / RL3 | Official test logins + permanent demo setup (code done, setup partial) | TODO (user) | Category types on demo categories, test Scrutineer, delete-test login | [ENV](tasks-detail.md#env) |
| EC1 | Daily `pg_cron` job: `isEventCompleted = true` the day after end date (registrations only) | ON HOLD (user will run) | User runs `supabase/proposed/2026-12-12_ec1_event_completed_job.sql` | [EC1](tasks-detail.md#ec1) |
| RR1 | Driver Requests after provisional results | ON HOLD (user 2026-12-23, organisers) | Don't build until reopened | [RR1](tasks-detail.md#rr1) |
| SC3 | Karting scrutiny sheet (MECO/IAME) | WAITING (official sheet from user) | Then spec + build like SC2 | [BACKLOG](tasks-detail.md#backlog) |
| SC1 | Printable sheet content per championship | WAITING (user's details) | scrutineer records spec | [BACKLOG](tasks-detail.md#backlog) |
| C5 | Scrutiny check lists (e.g. F4 fire extinguisher) + locked controls that look enabled | WAITING (organisers) / later (ui-designer) | Ask organisers | [C5](tasks-detail.md#c5) |
| S0 | Field matrices drafted (MECO/IAME/JK); scrutiny matrix TODO | WAITING (user sign-off + §9 answers) | Needed before S3–S5 | [S0-B2](tasks-detail.md#s0-b2) |

## Decisions needed from the user
D3 web hosting (blocks P3) · D5 long-term Firestore vs Supabase split · D7 is FlutterFlow export into a
feature frozen once its restructure starts (assume yes). Detail: [DECIDE](tasks-detail.md#decide).

## Backlog (TODO)
Full rows: [tasks-detail.md § BACKLOG](tasks-detail.md#backlog).
| ID | What | Owner | Status |
|---|---|---|---|
| T1b | Component tests for `lib/components/` + custom widgets | qa-reviewer | TODO |
| T1d | Widget/integration tests for DB-heavy screens | qa-reviewer | TODO (after S2) |
| T1e | Seams for custom actions (pure helpers out of private functions) | flutter-dev → qa | PARTIAL |
| T2 | CI on push: analyze + test + web build + notification rules (`.github/workflows/checks.yml`, 2026-12-26) | release-platform | CHECK (first run on GitHub) |
| R3 | Split route table (auth / driver / scrutineer), route-name constants | flutter-dev | TODO |
| R4 / R5 | go_router upgrade + dependency upgrade plan (small groups) | release-platform | TODO (after T2) |
| Q1 | Clean up analyzer warnings (behaviour-neutral) | flutter-dev | TODO (low) |
| S1–S7 | Restructure: target layout, repositories, shared registration/scrutiny sections, split sealing widget, remove FF runtime | flutter-dev (+ supabase-data, ui-designer) | TODO (in order, see detail) |
| U1 / U2 | Spacing/radii/components in design-system.md; replace hard-coded colours | ui-designer | TODO |
| SH1 | Scrutineer home middle tab → history page | ui-designer + flutter-dev | TODO (later, user) |
| P2 | Commit `ios/Podfile.lock` after the first `pod install` on the Mac | user | TODO |
| P3 | Web hosting | release-platform | DECIDE (D3) |
| E1 / E2b / E7 | Mac Flutter version to match 3.47.6; optional newer emulator image; iOS Simulator on the Mac | user | TODO |

## Deferred
X1 Supabase table security (user, 2026-11-27) · L1 delete legacy organiser pages (user schedules) · F1 next-year
items (age/weight checks, OK-Junior tyre text, IAME medical column, JK ID proof migration) · SL1 sealing page
review items (parked; seal page on hold) · VC1 vehicle scrutiny column migration ([VC1](tasks-detail.md#vc1),
[map](vc1-column-map.md)) · B2 JK round-1 full number range (next JK season, [S0-B2](tasks-detail.md#s0-b2)) ·
E3/E4 separate test DB (D6: no). Full rows: [BACKLOG](tasks-detail.md#backlog), [ENV](tasks-detail.md#env).

Done items: [archive/tasks-done.md](archive/tasks-done.md) (newest first; latest: EV1 event codes, user-tested 2026-12-23).
