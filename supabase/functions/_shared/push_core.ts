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

/** FCM v1 message for one device. */
export function fcmMessage(token: string, n: PushNotification) {
  return {
    message: {
      token,
      notification: { title: n.title, body: n.body },
      data: n.data,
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
