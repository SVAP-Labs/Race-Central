// Checks a Firebase login inside an Edge Function: the caller sends its ID
// token in the `x-firebase-token` header; it is verified against Google's
// public keys. (`register-device` still has its own copy: it is live and was
// left untouched.)

import { createRemoteJWKSet, jwtVerify } from "npm:jose@5.9.6";

const PROJECT_ID = Deno.env.get("FIREBASE_PROJECT_ID") ?? "race-control-01-2026";
const JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

/** Firebase uid from a valid ID token of this project, else null. */
export async function firebaseUid(idToken: string | null): Promise<string | null> {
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
