// Edge Function `send-push` (N1, 2026-12-20).
//
// Called only by the database triggers (pg_net) with the shared secret in the
// `x-race-notify-secret` header. Builds the notification text
// (../_shared/push_core.ts, see docs/push-notifications.md), finds the
// drivers' devices in `public.device_tokens` and sends through Firebase Cloud
// Messaging (HTTP v1) with a Google service account. Dead tokens are deleted.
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
  driverIdsOf,
  fcmMessage,
  isDeadTokenResponse,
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

async function tokensFor(driverIds: string[]): Promise<string[]> {
  const tokens = new Set<string>();
  for (const ids of chunk(driverIds, 200)) {
    const { data, error } = await supabase
      .from("device_tokens")
      .select("token")
      .in("app_user_id", ids);
    if (error) throw new Error(`device_tokens: ${error.message}`);
    for (const row of data ?? []) if (row.token) tokens.add(row.token);
  }
  return [...tokens];
}

async function sendAll(n: PushNotification, tokens: string[]) {
  const sa = serviceAccount();
  const accessToken = await googleAccessToken(sa);
  const url = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
  let sent = 0;
  let failed = 0;
  const dead: string[] = [];
  // 20 at a time keeps well inside FCM and Edge Function limits.
  for (const group of chunk(tokens, 20)) {
    await Promise.all(group.map(async (token) => {
      const res = await fetch(url, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(fcmMessage(token, n)),
      });
      if (res.ok) {
        sent++;
        return;
      }
      const body = await res.json().catch(() => null);
      if (isDeadTokenResponse(res.status, body)) dead.push(token);
      else failed++;
    }));
  }
  if (dead.length > 0) {
    await supabase.from("device_tokens").delete().in("token", dead);
  }
  return { sent, failed, removed: dead.length };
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
  try {
    const tokens = await tokensFor(driverIds);
    const result = tokens.length === 0
      ? { sent: 0, failed: 0, removed: 0 }
      : await sendAll(notification, tokens);
    console.log("send-push", notification.type, { drivers: driverIds.length, devices: tokens.length, ...result });
    return Response.json(result);
  } catch (e) {
    console.error("send-push failed", notification.type, String(e));
    return new Response("Failed", { status: 500 });
  }
});
