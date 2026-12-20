// Edge Function `register-device` (N1, 2026-12-20).
//
// The app calls it after login (register) and before sign-out / account
// delete (unregister). It checks the caller's FIREBASE login (ID token in the
// `x-firebase-token` header, verified against Google's public keys), finds the
// driver's `app_users` row by `firebase_uid`, and stores/removes the device
// token in `public.device_tokens` with the service role. The table itself is
// locked (RLS on, no policies), so the public app key can't read or write it.
//
// Deploy (user): supabase functions deploy register-device --no-verify-jwt
//   (--no-verify-jwt: the caller has a Firebase login, not a Supabase one; this
//   function verifies the Firebase token itself.)
// Secrets used: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY (provided by Supabase),
//   FIREBASE_PROJECT_ID (optional; defaults to the app's project).

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { createRemoteJWKSet, jwtVerify } from "npm:jose@5.9.6";
import { parseRegisterBody } from "../_shared/push_core.ts";

const PROJECT_ID = Deno.env.get("FIREBASE_PROJECT_ID") ?? "race-control-01-2026";
const JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

function reply(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

/** Firebase uid from a valid ID token of this project, else null. */
async function firebaseUid(idToken: string | null): Promise<string | null> {
  if (!idToken) return null;
  try {
    const { payload } = await jwtVerify(idToken, JWKS, {
      issuer: `https://securetoken.google.com/${PROJECT_ID}`,
      audience: PROJECT_ID,
    });
    return typeof payload.sub === "string" && payload.sub ? payload.sub : null;
  } catch {
    return null;
  }
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return reply(405, { error: "POST only" });

  const uid = await firebaseUid(req.headers.get("x-firebase-token"));
  if (!uid) return reply(401, { error: "Not logged in" });

  const body = parseRegisterBody(await req.json().catch(() => null));
  if (!body) return reply(400, { error: "Bad request" });

  const { data: user, error: userError } = await supabase
    .from("app_users")
    .select("id")
    .eq("firebase_uid", uid)
    .maybeSingle();
  if (userError) {
    console.error("register-device: user lookup failed", userError.message);
    return reply(500, { error: "Failed" });
  }
  if (!user) return reply(404, { error: "No profile" });

  if (body.action === "register") {
    // Upsert by token: a phone that changes account moves to the new driver.
    const { error } = await supabase.from("device_tokens").upsert(
      {
        token: body.token,
        app_user_id: user.id,
        platform: body.platform,
        updated_at: new Date().toISOString(),
      },
      { onConflict: "token" },
    );
    if (error) {
      console.error("register-device: upsert failed", error.message);
      return reply(500, { error: "Failed" });
    }
    return reply(200, { ok: true });
  }

  // Unregister: only this driver's own row for this token.
  const { error } = await supabase
    .from("device_tokens")
    .delete()
    .eq("token", body.token)
    .eq("app_user_id", user.id);
  if (error) {
    console.error("register-device: delete failed", error.message);
    return reply(500, { error: "Failed" });
  }
  return reply(200, { ok: true });
});
