// MONTERO CRM — Admin-only employee management
// Deploy as: supabase functions deploy employee-management
// Supabase provides SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY; SITE_URL is an optional redirect override.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: cors });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "Method not allowed" }, 405);

  const url = Deno.env.get("SUPABASE_URL");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !service) return reply({ error: "Function secrets are not configured." }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  const token = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
  const tokenParts = token.split(".");
  if (tokenParts.length !== 3 || !tokenParts[1]) {
    return reply({ error: "Sign-in required." }, 401);
  }

  // The Supabase Edge gateway verifies this JWT before this handler runs (verify_jwt=true).
  // Read only the verified subject here, then enforce the Admin role and active status
  // against the database using the server-only service-role client.
  let callerId = "";
  try {
    const payload = tokenParts[1].replace(/-/g, "+").replace(/_/g, "/");
    const decoded = JSON.parse(atob(payload.padEnd(Math.ceil(payload.length / 4) * 4, "=")));
    if (typeof decoded.sub === "string") callerId = decoded.sub;
  } catch {
    return reply({ error: "Invalid session token." }, 401);
  }
  if (!callerId) return reply({ error: "Invalid session token." }, 401);

  const admin = createClient(url, service, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: callerProfile, error: profileError } = await admin
    .from("profiles").select("role,is_active").eq("id", callerId).single();
  if (profileError || callerProfile?.role !== "admin" || callerProfile?.is_active !== true) {
    return reply({ error: "Only an active Admin can manage employees." }, 403);
  }

  let body: { action?: string; email?: string; full_name?: string; user_id?: string; is_active?: boolean };
  try { body = await req.json(); } catch { return reply({ error: "Invalid JSON body." }, 400); }

  if (body.action === "list") {
    const { data: authUsers, error: usersError } = await admin.auth.admin.listUsers({ page: 1, perPage: 1000 });
    if (usersError) return reply({ error: usersError.message }, 400);
    const { data: profiles, error: profilesError } = await admin
      .from("profiles").select("id,full_name,role,is_active,created_at");
    if (profilesError) return reply({ error: profilesError.message }, 400);
    const profileMap = new Map((profiles ?? []).map((p) => [p.id, p]));
    const employees = (authUsers.users ?? [])
      .map((u) => ({ id: u.id, email: u.email ?? "", ...(profileMap.get(u.id) ?? {}) }))
      .filter((u) => u.role === "marketing" || u.role === "admin");
    return reply({ employees });
  }

  if (body.action === "invite") {
    const email = (body.email ?? "").trim().toLowerCase();
    const full_name = (body.full_name ?? "").trim();
    if (!full_name || !email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return reply({ error: "Enter a valid employee name and email." }, 400);
    }
    // Prefer the trusted Pages origin that invoked the function so invites
    // opened from a branch preview return to that same preview deployment.
    // Only accept HTTPS hosts owned by this exact Pages project.
    const requestOrigin = req.headers.get("Origin") ?? "";
    let trustedOrigin = "";
    try {
      const parsedOrigin = new URL(requestOrigin);
      const hostname = parsedOrigin.hostname.toLowerCase();
      const labels = hostname.split(".");
      const isProjectPagesHost =
        parsedOrigin.protocol === "https:" &&
        (hostname === "montero-pharma-crm.pages.dev" ||
          (labels.length === 4 &&
            /^[a-z0-9-]+$/i.test(labels[0]) &&
            labels.slice(1).join(".") === "montero-pharma-crm.pages.dev"));
      if (isProjectPagesHost) trustedOrigin = parsedOrigin.origin;
    } catch {
      // Invalid or absent Origin: fall back to the configured production URL.
    }
    const siteUrl = trustedOrigin || Deno.env.get("SITE_URL") || "https://montero-pharma-crm.pages.dev";
    const { data, error } = await admin.auth.admin.inviteUserByEmail(email, {
      data: { full_name, role: "marketing" },
      redirectTo: siteUrl,
    });
    if (error || !data.user) return reply({ error: error?.message ?? "Invitation failed." }, 400);
    const { error: insertError } = await admin.from("profiles").upsert({
      id: data.user.id, full_name, role: "marketing", is_active: true,
    }, { onConflict: "id" });
    if (insertError) {
      await admin.auth.admin.deleteUser(data.user.id);
      return reply({ error: "Profile creation failed; invitation was rolled back. " + insertError.message }, 500);
    }
    return reply({ success: true, message: "Invitation sent.", user_id: data.user.id });
  }

  if (body.action === "set_active") {
    if (!body.user_id || typeof body.is_active !== "boolean") {
      return reply({ error: "User ID and active status are required." }, 400);
    }
    if (body.user_id === callerId) return reply({ error: "You cannot deactivate your own Admin account." }, 400);
    const { data: target, error: targetError } = await admin
      .from("profiles").select("role").eq("id", body.user_id).single();
    if (targetError || target?.role !== "marketing") return reply({ error: "Marketing employee not found." }, 404);
    const { error } = await admin.from("profiles").update({ is_active: body.is_active }).eq("id", body.user_id);
    if (error) return reply({ error: error.message }, 400);
    return reply({ success: true, is_active: body.is_active });
  }

  return reply({ error: "Unknown action." }, 400);
});
