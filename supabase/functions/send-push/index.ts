// Edge Function `send-push` (N1, 2026-12-20).
//
// Called only by the database triggers (pg_net) with the shared secret in the
// `x-race-notify-secret` header. Builds the notification text
// (../_shared/push_core.ts, see docs/push-notifications.md), stores one row per
// driver in `public.user_notifications` (N2, 2026-12-25), finds the
// drivers' devices in `public.device_tokens` and sends through Firebase Cloud
// Messaging (HTTP v1) with a Google service account. Dead tokens are deleted.
// A problem with the stored rows never stops the push itself.
// Logs counts only, never names or tokens.
//
// Deploy (user): supabase functions deploy send-push --no-verify-jwt
// Secrets (user, once):
//   supabase secrets set RACE_NOTIFY_SECRET=<same value as the Vault secret>
//   supabase secrets set FCM_SERVICE_ACCOUNT="$(cat <service-account>.json)"
//     (service account with only the "Firebase Cloud Messaging API Admin" role)
// Provided by Supabase: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { importPKCS8, SignJWT } from "npm:jose@5.9.6";
import {
  buildNotification,
  chunk,
  type DeviceResult,
  driverIdsOf,
  driversByStatus,
  fcmMessage,
  isDeadTokenResponse,
  notificationRows,
  type PushNotification,
  secretMatches,
} from "../_shared/push_core.ts";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

function serviceAccount(): ServiceAccount {
  return JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT") ?? "{}");
}

// Google OAuth access token, reused until shortly before it expires.
let cachedToken: { value: string; expiresAt: number } | null = null;

async function googleAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.expiresAt - 60 > now) return cachedToken.value;
  const assertion = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(sa.client_email)
    .setSubject(sa.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(await importPKCS8(sa.private_key, "RS256"));
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!res.ok) throw new Error(`Google token ${res.status}`);
  const json = await res.json();
  cachedToken = { value: json.access_token, expiresAt: now + (json.expires_in ?? 3600) };
  return cachedToken.value;
}

/** Stores the message for every driver, before sending. Returns driver id ->
 * row id; drivers missing from it could not be stored (logged, never thrown). */
async function saveNotifications(
  n: PushNotification,
  driverIds: string[],
  batchId: string,
): Promise<Map<string, string>> {
  const saved = new Map<string, string>();
  for (const rows of chunk(notificationRows(n, driverIds, batchId), 500)) {
    try {
      const { data, error } = await supabase
        .from("user_notifications")
        .insert(rows)
        .select("id, app_user_id");
      if (error) throw new Error(error.message);
      for (const row of data ?? []) saved.set(row.app_user_id, row.id);
    } catch (e) {
      console.error("send-push: not stored", n.type, String(e));
    }
  }
  return saved;
}

/** Records the push result on the stored rows (logged, never thrown). */
async function saveStatuses(batchId: string, driverIds: string[], results: DeviceResult[]) {
  for (const [status, ids] of Object.entries(driversByStatus(driverIds, results))) {
    for (const group of chunk(ids, 200)) {
      try {
        const { error } = await supabase
          .from("user_notifications")
          .update({ push_status: status })
          .eq("batch_id", batchId)
          .in("app_user_id", group);
        if (error) throw new Error(error.message);
      } catch (e) {
        console.error("send-push: status not stored", status, String(e));
      }
    }
  }
}

interface Device {
  token: string;
  driverId: string;
}

async function devicesFor(driverIds: string[]): Promise<Device[]> {
  const devices: Device[] = [];
  for (const ids of chunk(driverIds, 200)) {
    const { data, error } = await supabase
      .from("device_tokens")
      .select("token, app_user_id")
      .in("app_user_id", ids);
    if (error) throw new Error(`device_tokens: ${error.message}`);
    for (const row of data ?? []) {
      if (row.token) devices.push({ token: row.token, driverId: row.app_user_id });
    }
  }
  return devices;
}

async function sendAll(
  n: PushNotification,
  devices: Device[],
  rowIds: Map<string, string>,
): Promise<DeviceResult[]> {
  const sa = serviceAccount();
  const accessToken = await googleAccessToken(sa);
  const url = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
  const results: DeviceResult[] = [];
  const dead: string[] = [];

  async function sendOne({ token, driverId }: Device): Promise<DeviceResult["outcome"]> {
    try {
      const res = await fetch(url, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(fcmMessage(token, n, rowIds.get(driverId))),
      });
      if (res.ok) return "sent";
      const body = await res.json().catch(() => null);
      if (!isDeadTokenResponse(res.status, body)) return "failed";
      dead.push(token);
      return "dead";
    } catch {
      // One phone's network error must not stop the others.
      return "failed";
    }
  }

  // 20 at a time keeps well inside FCM and Edge Function limits.
  for (const group of chunk(devices, 20)) {
    await Promise.all(group.map(async (device) => {
      results.push({ driverId: device.driverId, outcome: await sendOne(device) });
    }));
  }
  if (dead.length > 0) {
    await supabase.from("device_tokens").delete().in("token", dead);
  }
  return results;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("POST only", { status: 405 });
  if (!secretMatches(req.headers.get("x-race-notify-secret"), Deno.env.get("RACE_NOTIFY_SECRET"))) {
    return new Response("Unauthorized", { status: 401 });
  }
  const payload = await req.json().catch(() => null);
  const notification = buildNotification(payload);
  const driverIds = driverIdsOf(payload);
  if (!notification || driverIds.length === 0) {
    return Response.json({ sent: 0, skipped: true });
  }
  const batchId = crypto.randomUUID();
  const rowIds = await saveNotifications(notification, driverIds, batchId);
  let devices: Device[] | null = null;
  try {
    devices = await devicesFor(driverIds);
    const results = devices.length === 0 ? [] : await sendAll(notification, devices, rowIds);
    await saveStatuses(batchId, driverIds, results);
    const count = (outcome: string) => results.filter((r) => r.outcome === outcome).length;
    const summary = {
      sent: count("sent"),
      failed: count("failed"),
      removed: count("dead"),
      stored: rowIds.size,
    };
    console.log("send-push", notification.type, {
      drivers: driverIds.length,
      devices: devices.length,
      ...summary,
    });
    return Response.json(summary);
  } catch (e) {
    console.error("send-push failed", notification.type, String(e));
    // Nothing went out: failed for drivers with a phone (all, if unknown).
    const targets = devices ? devices.map((d) => d.driverId) : driverIds;
    await saveStatuses(
      batchId,
      driverIds,
      targets.map((driverId) => ({ driverId, outcome: "failed" as const })),
    );
    return new Response("Failed", { status: 500 });
  }
});
