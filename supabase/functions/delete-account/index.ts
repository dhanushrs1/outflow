import { createClient } from "npm:@supabase/supabase-js@2.120.0";
import { hasRecentGoogleAuthentication, type CheckedClaims } from "./deletion_policy.ts";

const reply = (status: number, body: Record<string, unknown>) =>
  Response.json(body, { status, headers: { "Cache-Control": "no-store" } });

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") return reply(405, { error: "Method not allowed" });
  const bearer = request.headers.get("Authorization")?.match(/^Bearer (.+)$/i)?.[1];
  if (!bearer) return reply(401, { error: "Authentication required" });
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !key) return reply(503, { error: "Deletion service is not configured" });
  try {
    const admin = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
    // Auth verifies the actual bearer token against this Supabase project.
    const { data: { user }, error } = await admin.auth.getUser(bearer);
    if (error || !user || user.is_anonymous) return reply(401, { error: "Invalid session" });
    let claims: CheckedClaims;
    try {
      const payload = bearer.split(".")[1].replaceAll("-", "+").replaceAll("_", "/");
      claims = JSON.parse(atob(payload.padEnd(Math.ceil(payload.length / 4) * 4, "=")));
    } catch {
      return reply(401, { error: "Invalid token claims" });
    }
    if (!hasRecentGoogleAuthentication(claims, user.id, user.app_metadata?.provider, Date.now() / 1000)) {
      return reply(428, { error: "Sign in again with Google and retry within five minutes" });
    }
    const body = await request.json().catch(() => null);
    if (body?.confirmation !== "DELETE MY ACCOUNT") return reply(400, { error: "Explicit confirmation required" });
    // No caller-supplied user ID is accepted. Cascades remove this user's rows.
    const { error: deletionError } = await admin.auth.admin.deleteUser(user.id, false);
    if (deletionError) return reply(503, { error: "Account deletion failed" });
    return reply(200, { deleted: true });
  } catch {
    return reply(503, { error: "Deletion could not be completed" });
  }
});
