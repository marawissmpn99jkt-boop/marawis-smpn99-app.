import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

const DEVELOPER_ID = "c3ac5841-dd68-433c-a30b-8f2532a629a0";
const LONG_BAN_DURATION = "876000h";

function json(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return json(405, { error: "Metode tidak diizinkan." });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return json(503, { error: "Layanan pemblokiran belum dikonfigurasi." });
  }

  const authorization = request.headers.get("Authorization") ?? "";
  const token = authorization.replace(/^Bearer\s+/i, "");
  if (!token) return json(401, { error: "Silakan login terlebih dahulu." });

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: `Bearer ${token}` } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser(token);
  if (userError || !userData.user) {
    return json(401, { error: "Sesi login tidak valid. Silakan login ulang." });
  }
  if (userData.user.id !== DEVELOPER_ID) {
    return json(403, { error: "Fitur ini hanya dapat digunakan oleh Developer Marawis." });
  }

  let body: { action?: unknown; targetUserId?: unknown; reason?: unknown };
  try {
    body = await request.json();
  } catch {
    return json(400, { error: "Permintaan tidak valid." });
  }

  const action = body.action;
  const targetUserId = typeof body.targetUserId === "string" ? body.targetUserId.trim() : "";
  if (action !== "ban" && action !== "unban") {
    return json(400, { error: "Aksi tidak dikenal." });
  }
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(targetUserId)) {
    return json(400, { error: "Akun yang dipilih tidak valid." });
  }
  if (targetUserId === DEVELOPER_ID) {
    return json(403, { error: "Akun Developer tidak dapat diblokir dari panel ini." });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: target, error: targetError } = await admin
    .from("profiles")
    .select("id, full_name, email")
    .eq("id", targetUserId)
    .maybeSingle();
  if (targetError || !target) {
    return json(404, { error: "Akun tidak ditemukan di direktori Marawis." });
  }

  const now = new Date().toISOString();

  if (action === "ban") {
    const reason = typeof body.reason === "string" ? body.reason.trim() : "";
    if (reason.length < 5 || reason.length > 1000) {
      return json(400, { error: "Alasan pemblokiran wajib diisi (5–1000 karakter)." });
    }

    const { error: authBanError } = await admin.auth.admin.updateUserById(
      targetUserId,
      { ban_duration: LONG_BAN_DURATION },
    );
    if (authBanError) {
      return json(502, { error: "Supabase Auth belum berhasil memblokir akun. " + authBanError.message });
    }

    const { error: recordError } = await admin.from("account_bans").upsert({
      user_id: targetUserId,
      reason,
      banned_by: DEVELOPER_ID,
      is_active: true,
      banned_at: now,
      unbanned_at: null,
      updated_at: now,
    }, { onConflict: "user_id" });

    if (recordError) {
      await admin.auth.admin.updateUserById(targetUserId, { ban_duration: "none" });
      return json(500, { error: "Catatan pemblokiran gagal disimpan. Pemblokiran Auth dibatalkan." });
    }

    await admin.from("audit_logs").insert({
      actor_id: DEVELOPER_ID,
      action: "account_banned",
      target_table: "account_bans",
      target_id: targetUserId,
      details: { target_name: target.full_name, target_email: target.email, reason },
    });

    return json(200, { success: true, action: "ban", target });
  }

  const { data: previousBan } = await admin
    .from("account_bans")
    .select("reason")
    .eq("user_id", targetUserId)
    .maybeSingle();
  const { error: recordError } = await admin
    .from("account_bans")
    .update({ is_active: false, unbanned_at: now, updated_at: now })
    .eq("user_id", targetUserId);

  if (recordError) {
    return json(500, { error: "Catatan pemblokiran belum berhasil diperbarui." });
  }

  const { error: authUnbanError } = await admin.auth.admin.updateUserById(
    targetUserId,
    { ban_duration: "none" },
  );
  if (authUnbanError) {
    await admin.from("account_bans").update({ is_active: true, unbanned_at: null }).eq("user_id", targetUserId);
    return json(502, { error: "Akun belum berhasil dipulihkan. " + authUnbanError.message });
  }

  await admin.from("audit_logs").insert({
    actor_id: DEVELOPER_ID,
    action: "account_unbanned",
    target_table: "account_bans",
    target_id: targetUserId,
    details: { target_name: target.full_name, target_email: target.email, previous_reason: previousBan?.reason ?? null },
  });

  return json(200, { success: true, action: "unban", target });
});
