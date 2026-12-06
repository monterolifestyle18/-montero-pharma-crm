// MONTERO CRM — Admin-only employee management
// Deploy as: supabase functions deploy employee-management
// Required Edge Function secrets: SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY, SITE_URL
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": Deno.env.get("SITE_URL") ?? "*",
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
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anon || !service) return reply({ error: "Function secrets are not configured." }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  if (!authHeader.startsWith("Bearer ")) return reply({ error: "Sign-in required." }, 401);

  const callerClient = createClient(url, anon, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: { user: caller }, error: authError } = await callerClient.auth.getUser();
  if (authError || !caller) return reply({ error: "Invalid session." }, 401);

  const admin = createClient(url, service, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: callerProfile, error: profileError } = await admin
    .from("profiles").select("role,is_active").eq("id", caller.id).single();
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
    const siteUrl = Deno.env.get("SITE_URL");
    if (!siteUrl) return reply({ error: "SITE_URL secret is not configured." }, 500);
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
    if (body.user_id === caller.id) return reply({ error: "You cannot deactivate your own Admin account." }, 400);
    const { data: target, error: targetError } = await admin
      .from("profiles").select("role").eq("id", body.user_id).single();
    if (targetError || target?.role !== "marketing") return reply({ error: "Marketing employee not found." }, 404);
    const { error } = await admin.from("profiles").update({ is_active: body.is_active }).eq("id", body.user_id);
    if (error) return reply({ error: error.message }, 400);
    return reply({ success: true, is_active: body.is_active });
  }

  return reply({ error: "Unknown action." }, 400);
});
