// Run: node --test supabase/functions/_shared/push_core.test.ts
// (Node 22.18+ runs TypeScript directly.) Pure rules only: no Supabase/FCM.
import test from "node:test";
import assert from "node:assert/strict";
import {
  buildNotification,
  chunk,
  driverIdsOf,
  driversByStatus,
  fcmMessage,
  isDeadTokenResponse,
  listSince,
  MARK_READ_MAX,
  notificationRows,
  parseMyNotificationsBody,
  parseRegisterBody,
  REMARKS_MAX,
  secretMatches,
} from "./push_core.ts";

test("N-01 new notice -> noticeboard of the event", () => {
  const n = buildNotification({
    type: "N-01", event_id: "e1", event_name: "Winter Cup R2", notice_title: " Revised briefing time ",
  })!;
  assert.equal(n.title, "New notice · Winter Cup R2");
  assert.equal(n.body, "Revised briefing time");
  assert.deepEqual(n.data, { type: "N-01", event_id: "e1", screen: "noticeboard", event_name: "Winter Cup R2" });
  assert.equal(buildNotification({ type: "N-01", notice_title: "x" }), null, "needs event_id");
  assert.equal(buildNotification({ type: "N-01", event_id: "e1" })!.body, "Open the noticeboard to read it.");
});

test("N-02 entry approved", () => {
  const n = buildNotification({ type: "N-02", event_id: "e1", event_name: "Winter Cup R2" })!;
  assert.equal(n.title, "Entry approved");
  assert.equal(n.body, "Your entry for Winter Cup R2 is approved. See you on Race Day!");
  assert.equal(n.data.screen, "race_day");
  assert.equal(buildNotification({ type: "N-02" })!.body, "Your entry is approved. See you on Race Day!");
});

test("N-03 scrutiny OK: part, or complete when the other part is already OK", () => {
  const v = buildNotification({ type: "N-03", part: "vehicle", entry_number: 12, event_name: "R2" })!;
  assert.equal(v.title, "Vehicle scrutiny OK");
  assert.equal(v.body, "#12 · R2");
  const d = buildNotification({ type: "N-03", part: "driver", event_name: "R2" })!;
  assert.equal(d.title, "Driver scrutiny OK");
  assert.equal(d.body, "R2");
  const c = buildNotification({ type: "N-03", part: "driver", complete: true, entry_number: 7, event_name: "R2" })!;
  assert.equal(c.title, "Scrutiny complete");
  assert.equal(c.body, "Vehicle and driver scrutiny OK · #7 · R2");
  assert.equal(buildNotification({ type: "N-03", part: "tyres" }), null);
});

test("N-04 remarks: trimmed, whitespace collapsed, max 120 chars", () => {
  const n = buildNotification({ type: "N-04", part: "vehicle", remarks: "  Fix\n chain   guard " })!;
  assert.equal(n.title, "Scrutineer remarks · Vehicle");
  assert.equal(n.body, "Fix chain guard");
  const long = buildNotification({ type: "N-04", part: "driver", remarks: "a".repeat(300) })!;
  assert.equal(long.body.length, REMARKS_MAX);
  assert.ok(long.body.endsWith("…"));
  assert.equal(buildNotification({ type: "N-04", part: "driver", remarks: "   " }), null);
});

test("unknown payloads send nothing; data values are strings", () => {
  assert.equal(buildNotification(null), null);
  assert.equal(buildNotification({}), null);
  assert.equal(buildNotification({ type: "N-99" }), null);
  for (const v of Object.values(buildNotification({ type: "N-02" })!.data)) {
    assert.equal(typeof v, "string");
  }
});

test("driver ids: unique, trimmed, non-empty", () => {
  assert.deepEqual(driverIdsOf({ driver_ids: ["a", " a ", "", null, "b"] }), ["a", "b"]);
  assert.deepEqual(driverIdsOf({}), []);
  assert.deepEqual(driverIdsOf(null), []);
});

test("chunk, dead tokens, FCM message", () => {
  assert.deepEqual(chunk([1, 2, 3, 4, 5], 2), [[1, 2], [3, 4], [5]]);
  assert.equal(isDeadTokenResponse(404, {}), true);
  assert.equal(isDeadTokenResponse(400, { error: { details: [{ errorCode: "UNREGISTERED" }] } }), true);
  assert.equal(isDeadTokenResponse(400, { error: { details: [{ errorCode: "INVALID_ARGUMENT" }] } }), false);
  assert.equal(isDeadTokenResponse(500, null), false);
  const m = fcmMessage("tok", buildNotification({ type: "N-02" })!);
  assert.equal(m.message.token, "tok");
  assert.equal(m.message.notification.title, "Entry approved");
});

test("secret compare", () => {
  assert.equal(secretMatches("abc", "abc"), true);
  assert.equal(secretMatches("abd", "abc"), false);
  assert.equal(secretMatches(null, "abc"), false);
  assert.equal(secretMatches("abc", undefined), false);
  assert.equal(secretMatches("ab", "abc"), false);
});

test("register body check", () => {
  assert.deepEqual(parseRegisterBody({ action: "register", token: " t ", platform: "Android" }),
    { action: "register", token: "t", platform: "Android" });
  assert.equal(parseRegisterBody({ action: "delete", token: "t", platform: "iOS" }), null);
  assert.equal(parseRegisterBody({ action: "register", token: "", platform: "iOS" }), null);
  assert.equal(parseRegisterBody({ action: "register", token: "t", platform: "web" }), null);
  assert.equal(parseRegisterBody(null), null);
});

const UID = "3b3c58c3-9d99-496a-b127-68a5998c7452";

test("N2 stored rows: one per driver, same batch and text; bad event id -> null", () => {
  const n = buildNotification({ type: "N-01", event_id: UID, event_name: "R2", notice_title: "Grid" })!;
  const rows = notificationRows(n, ["d1", "d2"], "b1");
  assert.deepEqual(rows.map((r) => [r.batch_id, r.app_user_id]), [["b1", "d1"], ["b1", "d2"]]);
  assert.equal(rows[0].title, "New notice · R2");
  assert.equal(rows[0].body, "Grid");
  assert.equal(rows[0].event_id, UID);
  assert.equal(rows[0].data.screen, "noticeboard");
  assert.equal(notificationRows(buildNotification({ type: "N-02" })!, ["d1"], "b1")[0].event_id, null);
});

test("N2 push message carries the driver's row id only when stored", () => {
  const n = buildNotification({ type: "N-02" })!;
  assert.equal(fcmMessage("t", n, UID).message.data.notification_id, UID);
  assert.equal("notification_id" in fcmMessage("t", n).message.data, false);
  assert.equal("notification_id" in n.data, false, "shared data is not changed");
});

test("N2 push status per driver", () => {
  assert.deepEqual(
    driversByStatus(["two", "bad", "dead", "none"], [
      { driverId: "two", outcome: "failed" },
      { driverId: "two", outcome: "sent" },
      { driverId: "bad", outcome: "dead" },
      { driverId: "bad", outcome: "failed" },
      { driverId: "dead", outcome: "dead" },
    ]),
    { sent: ["two"], failed: ["bad"], no_device: ["dead", "none"] },
  );
});

test("N2 list goes back 90 days", () => {
  assert.equal(listSince(new Date("2026-12-25T10:00:00Z")), "2026-09-26T10:00:00.000Z");
});

test("N2 my-notifications body check", () => {
  assert.deepEqual(parseMyNotificationsBody({ action: "count" }), { action: "count" });
  assert.deepEqual(parseMyNotificationsBody({ action: "list" }), { action: "list", before: null });
  const before = "2026-12-25T10:00:00.123456+00:00";
  assert.deepEqual(parseMyNotificationsBody({ action: "list", before }), { action: "list", before });
  assert.equal(parseMyNotificationsBody({ action: "list", before: "yesterday" }), null);
  assert.equal(parseMyNotificationsBody({ action: "list", before: "2026-99-99T10:00:00Z" }), null);
  assert.deepEqual(parseMyNotificationsBody({ action: "mark_read", ids: [UID] }), { action: "mark_read", ids: [UID] });
  assert.equal(parseMyNotificationsBody({ action: "mark_read", ids: [] }), null);
  assert.equal(parseMyNotificationsBody({ action: "mark_read", ids: [UID, "x"] }), null);
  assert.equal(parseMyNotificationsBody({ action: "mark_read", ids: Array(MARK_READ_MAX + 1).fill(UID) }), null);
  assert.equal(parseMyNotificationsBody({ action: "delete" }), null);
  assert.equal(parseMyNotificationsBody(null), null);
});
