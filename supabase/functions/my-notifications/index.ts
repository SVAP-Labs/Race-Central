// Edge Function `my-notifications` (N2, 2026-12-25).
//
// The signed-in driver's own notification list. It checks the caller's
// FIREBASE login (`x-firebase-token` header), finds their `app_users` row by
// `firebase_uid`, and only ever reads or changes rows of that user in
// `public.user_notifications` (locked table: RLS on, no policies).
//
// POST body:
//   { action: "list", before?: "<last_sent_at of the last row>" }
//       -> { items: [...], unread: n }   newest first, 50 per page
//   { action: "count" }                  -> { unread: n }
//   { action: "mark_read", ids: [...] }  -> { ok: true }   (up to 100 ids)
// Only the last 90 days are listed and counted; older rows stay as history.
//
// Deploy (user): npx supabase functions deploy my-notifications
//   --no-verify-jwt --use-api --project-ref rapbhkvgkjmcmlbamwlz
//   (--no-verify-jwt: Firebase login, verified here.)
// Provided by Supabase: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { firebaseUid } from "../_shared/firebase_auth.ts";
import { LIST_PAGE_SIZE, listSince, parseMyNotificationsBody } from "../_shared/push_core.ts";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

// The web app calls this from a browser. "*" is safe: access depends on the
// Firebase token in the header, never on cookies.
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-firebase-token",
};

function reply(status: number, body: Record<string, unknown>): Response {
  return Response.json(body, { status, headers: CORS });
}

async function unreadCount(userId: string): Promise<number> {
  const { count, error } = await supabase
    .from("user_notifications")
    .select("id", { count: "exact", head: true })
    .eq("app_user_id", userId)
    .is("read_at", null)
    .gte("last_sent_at", listSince(new Date()));
  if (error) throw new Error(`count: ${error.message}`);
  return count ?? 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
  if (req.method !== "POST") return reply(405, { error: "POST only" });

  const uid = await firebaseUid(req.headers.get("x-firebase-token"));
  if (!uid) return reply(401, { error: "Not logged in" });

  const body = parseMyNotificationsBody(await req.json().catch(() => null));
  if (!body) return reply(400, { error: "Bad request" });

  try {
    const { data: user, error: userError } = await supabase
      .from("app_users")
      .select("id")
      .eq("firebase_uid", uid)
      .maybeSingle();
    if (userError) throw new Error(`user lookup: ${userError.message}`);
    if (!user) return reply(404, { error: "No profile" });

    if (body.action === "count") {
      return reply(200, { unread: await unreadCount(user.id) });
    }

    if (body.action === "mark_read") {
      const { error } = await supabase
        .from("user_notifications")
        .update({ read_at: new Date().toISOString() })
        .eq("app_user_id", user.id) // never another user's rows
        .in("id", body.ids)
        .is("read_at", null); // keep the first read time
      if (error) throw new Error(`mark_read: ${error.message}`);
      return reply(200, { ok: true });
    }

    let query = supabase
      .from("user_notifications")
      .select("id, type, title, body, event_id, data, created_at, last_sent_at, read_at")
      .eq("app_user_id", user.id)
      .gte("last_sent_at", listSince(new Date()))
      .order("last_sent_at", { ascending: false })
      .limit(LIST_PAGE_SIZE);
    if (body.before) query = query.lt("last_sent_at", body.before);
    const { data: items, error } = await query;
    if (error) throw new Error(`list: ${error.message}`);
    return reply(200, { items: items ?? [], unread: await unreadCount(user.id) });
  } catch (e) {
    console.error("my-notifications failed", body.action, String(e));
    return reply(500, { error: "Failed" });
  }
});
