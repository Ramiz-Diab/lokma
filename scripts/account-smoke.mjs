// Account deletion end-to-end against the LOCAL stack (needs `npx supabase functions serve`).
// Uses the throwaway test number 050-0000003. Run scripts/smoke.mjs first (approved test kitchen).
// Usage: node scripts/account-smoke.mjs
import { execSync } from 'node:child_process';

const env = JSON.parse(execSync('npx -y supabase@latest status -o json', { encoding: 'utf8' }));
const API = env.API_URL;
const ANON = env.ANON_KEY;
let passed = 0;
const ok = (c, m) => { if (!c) throw new Error(`FAILED: ${m}`); passed++; console.log(`ok - ${m}`); };
const sql = (q) => execSync(`docker exec -i supabase_db_lokma psql -U postgres -At -c "${q.replace(/\s+/g, ' ').replace(/"/g, '\\"')}"`, { encoding: 'utf8' }).trim();

async function call(path, { token, method = 'GET', body, headers = {} } = {}) {
  const res = await fetch(`${API}${path}`, {
    method,
    headers: { apikey: ANON, Authorization: `Bearer ${token ?? ANON}`, 'Content-Type': 'application/json', ...headers },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const t = await res.text();
  let json = null; try { json = t ? JSON.parse(t) : null; } catch { json = t; }
  return { status: res.status, json };
}
async function login(phone, code) {
  for (let i = 0; i < 8; i++) {
    const r = await call('/auth/v1/otp', { method: 'POST', body: { phone } });
    if (r.status === 200) break;
    await new Promise((x) => setTimeout(x, 2000));
  }
  const v = await call('/auth/v1/verify', { method: 'POST', body: { type: 'sms', phone, token: code } });
  return { token: v.json.access_token, id: v.json.user.id };
}
for (let i = 0; i < 60; i++) {
  try { if ((await fetch(`${API}/functions/v1/delete-account`, { method: 'OPTIONS' })).status === 200) break; } catch {}
  await new Promise((x) => setTimeout(x, 1000));
}

const cook = await login('+972500000001', '111111');
const temp = await login('+972500000003', '333333');
await call(`/rest/v1/profiles?id=eq.${temp.id}`, { token: temp.token, method: 'PATCH', body: { full_name: 'حساب مؤقت' } });

const kitchen = (await call(`/rest/v1/kitchens?owner_id=eq.${cook.id}&select=id`, { token: cook.token })).json[0];
const today = (await call('/rest/v1/rpc/il_today', { token: cook.token, method: 'POST', body: {} })).json;
const dish = (await call('/rest/v1/dishes', { token: cook.token, method: 'POST', headers: { Prefer: 'return=representation' },
  body: { kitchen_id: kitchen.id, name: `حذف ${Date.now()}`, price_agorot: 2000, allergens_confirmed_at: new Date().toISOString() } })).json[0];
await call('/rest/v1/rpc/set_dish_day', { token: cook.token, method: 'POST', body: { p_dish_id: dish.id, p_day: today, p_portions_total: 3 } });
const order = (await call('/rest/v1/rpc/place_order', { token: temp.token, method: 'POST', body: {
  p_kitchen_id: kitchen.id, p_for_day: today, p_fulfilment: 'pickup', p_items: [{ dish_id: dish.id, qty: 1 }], p_idempotency_key: crypto.randomUUID() } })).json;
ok(order.id, 'throwaway user placed an order');

let r = await call('/functions/v1/delete-account', { token: temp.token, method: 'POST', body: {} });
ok(r.status === 409 && r.json.error === 'LOKMA_OPEN_ORDERS', 'deletion refused while the order is open');

await call('/rest/v1/rpc/set_order_status', { token: cook.token, method: 'POST', body: { p_order_id: order.id, p_to: 'rejected' } });
r = await call('/functions/v1/delete-account', { token: temp.token, method: 'POST', body: {} });
ok(r.status === 200 && r.json.ok === true, 'account deleted once nothing is open');

ok(sql(`select count(*) from auth.users where id = '${temp.id}'`) === '0', 'auth user removed');
ok(sql(`select count(*) from public.profiles where id = '${temp.id}'`) === '0', 'profile removed');
ok(sql(`select (customer_id is null and customer_name = '')::text from public.orders where id = '${order.id}'`) === 'true',
  'order record kept, detached from the person');

r = await call('/functions/v1/delete-account', { method: 'POST', body: {} });
ok(r.status === 401, 'guests cannot call delete-account');

console.log(`\nALL ${passed} ACCOUNT CHECKS PASSED`);
