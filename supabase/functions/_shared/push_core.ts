// Push notifications N-01..N-04 (docs/push-notifications.md): pure rules, no
// imports, so they run in the Edge Functions (Deno) and in `node --test`.
//
// The database triggers (supabase/proposed/2026-12-20_n1_push_notifications.sql)
// post a payload like:
//   { type: "N-01" | "N-02" | "N-03" | "N-04",
//     driver_ids: ["<app_users.id>", ...],
//     event_id, event_name, entry_number, notice_title,
//     part: "vehicle" | "driver", complete: true|false, remarks }

export const REMARKS_MAX = 120;

export interface PushNotification {
  type: string;
  title: string;
  body: string;
  /** FCM data values must be strings. */
  data: Record<string, string>;
}

// deno-lint-ignore no-explicit-any
type Payload = Record<string, any>;

function text(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function joinParts(...parts: unknown[]): string {
  return parts.map(text).filter((p) => p.length > 0).join(" · ");
}

function entryLabel(entryNumber: unknown): string {
  if (entryNumber === null || entryNumber === undefined) return "";
  const s = String(entryNumber).trim();
  return s.length > 0 ? `#${s}` : "";
}

function shorten(value: unknown, max: number): string {
  const s = text(value).replace(/\s+/g, " ");
  return s.length <= max ? s : `${s.slice(0, max - 1).trimEnd()}…`;
}

/** Notification for [payload], or null when unknown/incomplete (nothing sent). */
export function buildNotification(payload: unknown): PushNotification | null {
  if (!payload || typeof payload !== "object") return null;
  const p = payload as Payload;
  const type = text(p.type);
  const eventId = text(p.event_id);
  const eventName = text(p.event_name);
  const data = { type, event_id: eventId };

  switch (type) {
    case "N-01": {
      if (!eventId) return null;
      return {
        type,
        title: joinParts("New notice", eventName),
        body: text(p.notice_title) || "Open the noticeboard to read it.",
        data: { ...data, screen: "noticeboard", event_name: eventName },
      };
    }
    case "N-02":
      return {
        type,
        title: "Entry approved",
        body: eventName
          ? `Your entry for ${eventName} is approved. See you on Race Day!`
          : "Your entry is approved. See you on Race Day!",
        data: { ...data, screen: "race_day" },
      };
    case "N-03": {
      const part = text(p.part);
      if (part !== "vehicle" && part !== "driver") return null;
      const where = joinParts(entryLabel(p.entry_number), eventName);
      if (p.complete === true) {
        return {
          type,
          title: "Scrutiny complete",
          body: joinParts("Vehicle and driver scrutiny OK", where),
          data: { ...data, screen: "race_day" },
        };
      }
      return {
        type,
        title: part === "vehicle" ? "Vehicle scrutiny OK" : "Driver scrutiny OK",
        body: where || "See Race Day for details.",
        data: { ...data, screen: "race_day" },
      };
    }
    case "N-04": {
      const part = text(p.part);
      const remarks = shorten(p.remarks, REMARKS_MAX);
      if ((part !== "vehicle" && part !== "driver") || !remarks) return null;
      return {
        type,
        title: `Scrutineer remarks · ${part === "vehicle" ? "Vehicle" : "Driver"}`,
        body: remarks,
        data: { ...data, screen: "race_day" },
      };
    }
    default:
      return null;
  }
}

/** Unique, non-empty driver ids from the payload. */
export function driverIdsOf(payload: unknown): string[] {
  const ids = (payload as Payload | null)?.driver_ids;
  if (!Array.isArray(ids)) return [];
  return [...new Set(ids.map(text).filter((id) => id.length > 0))];
}

export function chunk<T>(items: T[], size: number): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < items.length; i += size) out.push(items.slice(i, i + size));
  return out;
}

/** FCM v1 answer meaning the token is dead (app removed / token replaced). */
export function isDeadTokenResponse(status: number, body: unknown): boolean {
  if (status === 404) return true;
  // deno-lint-ignore no-explicit-any
  const details = (body as any)?.error?.details;
  return Array.isArray(details) &&
    details.some((d) => d && d.errorCode === "UNREGISTERED");
}

/** FCM v1 message for one device. [notificationId] = the driver's stored row,
 * so a tap can mark it as read (older app versions ignore it). */
export function fcmMessage(token: string, n: PushNotification, notificationId?: string) {
  return {
    message: {
      token,
      notification: { title: n.title, body: n.body },
      data: notificationId ? { ...n.data, notification_id: notificationId } : n.data,
      android: { priority: "HIGH", notification: { color: "#0A47A2" } },
      apns: { payload: { aps: { sound: "default" } } },
    },
  };
}

/** Constant-time string compare for the shared secret. */
export function secretMatches(given: string | null, expected: string | undefined): boolean {
  if (!given || !expected || given.length !== expected.length) return false;
  let diff = 0;
  for (let i = 0; i < given.length; i++) diff |= given.charCodeAt(i) ^ expected.charCodeAt(i);
  return diff === 0;
}

/** register-device body check: action + token + platform. */
export function parseRegisterBody(body: unknown):
  | { action: "register" | "unregister"; token: string; platform: "Android" | "iOS" }
  | null {
  if (!body || typeof body !== "object") return null;
  const b = body as Payload;
  const action = text(b.action);
  const token = text(b.token);
  const platform = text(b.platform);
  if (action !== "register" && action !== "unregister") return null;
  if (!token || token.length > 4096) return null;
  if (platform !== "Android" && platform !== "iOS") return null;
  return { action, token, platform };
}

// ---------------------------------------------------------------------------
// N2: stored notifications (public.user_notifications)
// ---------------------------------------------------------------------------

export const LIST_PAGE_SIZE = 50;
export const LIST_DAYS = 90;
export const MARK_READ_MAX = 100;

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** One row per driver for a message; the table fills in the other columns. */
export function notificationRows(n: PushNotification, driverIds: string[], batchId: string) {
  const eventId = n.data.event_id ?? "";
  return driverIds.map((id) => ({
    batch_id: batchId,
    app_user_id: id,
    type: n.type,
    title: n.title,
    body: n.body,
    event_id: UUID.test(eventId) ? eventId : null,
    data: n.data,
  }));
}

export type PushStatus = "sent" | "failed" | "no_device";

export interface DeviceResult {
  driverId: string;
  outcome: "sent" | "failed" | "dead";
}

/** Drivers grouped by push result. A driver with several phones counts as sent
 * when one accepted it; only dead tokens (or none) = no device. */
export function driversByStatus(
  driverIds: string[],
  results: DeviceResult[],
): Record<PushStatus, string[]> {
  const out: Record<PushStatus, string[]> = { sent: [], failed: [], no_device: [] };
  for (const id of driverIds) {
    const own = results.filter((r) => r.driverId === id).map((r) => r.outcome);
    if (own.includes("sent")) out.sent.push(id);
    else if (own.includes("failed")) out.failed.push(id);
    else out.no_device.push(id);
  }
  return out;
}

/** Oldest send time the driver's list shows. */
export function listSince(now: Date): string {
  return new Date(now.getTime() - LIST_DAYS * 24 * 60 * 60 * 1000).toISOString();
}

export type MyNotificationsBody =
  | { action: "list"; before: string | null }
  | { action: "count" }
  | { action: "mark_read"; ids: string[] };

/** my-notifications body check; null = bad request. */
export function parseMyNotificationsBody(body: unknown): MyNotificationsBody | null {
  if (!body || typeof body !== "object") return null;
  const b = body as Payload;
  switch (text(b.action)) {
    case "count":
      return { action: "count" };
    case "list": {
      if (b.before === undefined || b.before === null) return { action: "list", before: null };
      const before = text(b.before);
      // Kept as sent: a JS Date would drop the microseconds and repeat a row.
      return /^\d{4}-\d{2}-\d{2}T[\d:.]+(Z|[+-]\d{2}:\d{2})$/.test(before) &&
          !Number.isNaN(Date.parse(before))
        ? { action: "list", before }
        : null;
    }
    case "mark_read": {
      if (!Array.isArray(b.ids) || b.ids.length === 0 || b.ids.length > MARK_READ_MAX) return null;
      const ids = b.ids.map(text);
      return ids.every((id) => UUID.test(id)) ? { action: "mark_read", ids } : null;
    }
    default:
      return null;
  }
}
