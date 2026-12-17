// Supabase Edge Function: create-user (hanya administrator yang boleh memanggil)
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors = {"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const j = (o: unknown, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
  try {
    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const tok = (req.headers.get("Authorization") || "").replace("Bearer ", "");
    const { data: { user } } = await admin.auth.getUser(tok);
    if (!user) return j({ error: "Belum login" }, 401);
    const { data: me } = await admin.from("profiles").select("role").eq("id", user.id).single();
    if (me?.role !== "admin") return j({ error: "Hanya administrator yang boleh mengelola akun" }, 403);
    const b = await req.json();
    const u = String(b.username || "").trim().toLowerCase();
    if (!/^[a-z0-9._-]{3,30}$/.test(u)) return j({ error: "Username 3-30 karakter: huruf, angka, titik, strip" }, 400);
    if (b.action === "create") {
      if (!["guru", "siswa"].includes(b.role) || String(b.password || "").length < 6) return j({ error: "Data akun tidak valid" }, 400);
      const { data, error } = await admin.auth.admin.createUser({ email: u + "@kirana.id", password: b.password, email_confirm: true });
      if (error) return j({ error: error.message }, 400);
      const { error: e2 } = await admin.from("profiles").insert({ id: data.user.id, username: u, role: b.role, nama: b.nama || u });
      if (e2) { await admin.auth.admin.deleteUser(data.user.id); return j({ error: e2.message }, 400); }
      return j({ ok: true });
    }
    const { data: p } = await admin.from("profiles").select("id,role").eq("username", u).single();
    if (!p) return j({ error: "Akun login untuk username ini belum ada" }, 404);
    if (p.role === "admin") return j({ error: "Akun admin tidak bisa diubah dari sini" }, 403);
    if (b.action === "update") {
      if (b.nama) await admin.from("profiles").update({ nama: b.nama }).eq("id", p.id);
      if (b.password) { const { error } = await admin.auth.admin.updateUserById(p.id, { password: b.password }); if (error) return j({ error: error.message }, 400); }
      return j({ ok: true });
    }
    if (b.action === "delete") { await admin.auth.admin.deleteUser(p.id); return j({ ok: true }); }
    return j({ error: "Aksi tidak dikenal" }, 400);
  } catch (e) { return j({ error: String(e) }, 500); }
});
