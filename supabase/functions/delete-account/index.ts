// Deletes the caller's account: first erases personal data as the user
// (prepare_account_deletion, which refuses while orders are in progress), then removes
// the auth user with the service role. Order records remain, detached from the person.

import { createClient } from "npm:@supabase/supabase-js@2";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "method" }, 405);

  const url = Deno.env.get("SUPABASE_URL")!;
  const asUser = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
    auth: { persistSession: false },
  });
  const { data: user, error: userErr } = await asUser.auth.getUser();
  if (userErr || !user?.user) return json({ error: "LOKMA_AUTH_REQUIRED" }, 401);

  const { error: prepErr } = await asUser.rpc("prepare_account_deletion");
  if (prepErr) {
    const code = prepErr.message.includes("LOKMA_OPEN_ORDERS") ? "LOKMA_OPEN_ORDERS" : "LOKMA_INTERNAL";
    return json({ error: code }, code === "LOKMA_OPEN_ORDERS" ? 409 : 500);
  }

  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
  const { error: delErr } = await admin.auth.admin.deleteUser(user.user.id);
  if (delErr) {
    console.error("deleteUser failed", delErr.message);
    return json({ error: "LOKMA_INTERNAL" }, 500);
  }
  return json({ ok: true });
});
