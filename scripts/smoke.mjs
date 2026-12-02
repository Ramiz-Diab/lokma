// End-to-end smoke test against the LOCAL Supabase stack (npx supabase start).
// Exercises real phone-OTP auth (test numbers), RLS, RPCs and Storage policies.
// Usage: node scripts/smoke.mjs
import { execSync } from 'node:child_process';

const env = JSON.parse(execSync('npx -y supabase@latest status -o json', { encoding: 'utf8' }));
const API = env.API_URL;
const ANON = env.ANON_KEY;
const DB_CONTAINER = 'supabase_db_lokma';

let passed = 0;
function ok(cond, msg) {
  if (!cond) throw new Error(`FAILED: ${msg}`);
  passed++;
  console.log(`ok - ${msg}`);
}

function sql(q) {
  const oneLine = q.replace(/\s+/g, ' ').replace(/"/g, '\\"');
  return execSync(`docker exec -i ${DB_CONTAINER} psql -U postgres -At -c "${oneLine}"`, {
    encoding: 'utf8',
  }).trim();
}

async function call(path, { token, method = 'GET', body, headers = {} } = {}) {
  const res = await fetch(`${API}${path}`, {
    method,
    headers: {
      apikey: ANON,
      Authorization: `Bearer ${token ?? ANON}`,
      'Content-Type': 'application/json',
      ...headers,
    },
    body: body === undefined ? undefined : typeof body === 'string' || body instanceof Uint8Array ? body : JSON.stringify(body),
  });
  const text = await res.text();
  let json = null;
  try { json = text ? JSON.parse(text) : null; } catch { json = text; }
  return { status: res.status, json };
}

async function login(phone, code) {
  let otp;
  for (let i = 0; i < 6; i++) {
    otp = await call('/auth/v1/otp', { method: 'POST', body: { phone } });
    if (otp.status !== 429) break;
    await new Promise((r) => setTimeout(r, 2000)); // local SMS rate limit
  }
  if (otp.status !== 200) throw new Error(`otp ${phone}: ${otp.status} ${JSON.stringify(otp.json)}`);
  const v = await call('/auth/v1/verify', { method: 'POST', body: { type: 'sms', phone, token: code } });
  if (v.status !== 200) throw new Error(`verify ${phone}: ${v.status} ${JSON.stringify(v.json)}`);
  return { token: v.json.access_token, id: v.json.user.id };
}

const rpc = (fn, token, params) => call(`/rest/v1/rpc/${fn}`, { token, method: 'POST', body: params });
const rep = { Prefer: 'return=representation' };

// Fresh start for repeatable runs.
// Orders deliberately block account deletion (business records), so remove them first.
sql(`with u as (select id from auth.users where phone in ('972500000001','972500000002','972500000009'))
     delete from public.orders o where o.customer_id in (select id from u)
        or o.kitchen_id in (select k.id from public.kitchens k where k.owner_id in (select id from u))`);
sql(`delete from auth.users where phone in ('972500000001','972500000002','972500000009')`);
// Local test data only: drop kitchens left without an owner by earlier runs.
sql(`delete from public.orders where kitchen_id in (select id from public.kitchens where owner_id is null)`);
sql(`delete from public.kitchens where owner_id is null`);

const cook = await login('+972500000001', '111111');
const cust = await login('+972500000002', '222222');
const admin = await login('+972500000009', '999999');
ok(cook.token && cust.token && admin.token, 'phone OTP login works for test numbers');
const bad = await call('/auth/v1/verify', { method: 'POST', body: { type: 'sms', phone: '+972500000002', token: '000000' } });
ok(bad.status >= 400, 'wrong OTP code is rejected');
sql(`update public.profiles set is_admin = true where id = '${admin.id}'`);

let r = await call('/rest/v1/profiles?select=*', { token: cust.token });
ok(r.status === 200 && r.json.length === 1, 'profile auto-created, customer sees only own profile');
r = await call(`/rest/v1/profiles?id=eq.${cust.id}`, { token: cust.token, method: 'PATCH', body: { full_name: 'ليلى' } });
ok(r.status === 204, 'customer updates own name');
r = await call(`/rest/v1/profiles?id=eq.${cust.id}`, { token: cust.token, method: 'PATCH', body: { is_admin: true } });
ok(r.status >= 400, 'customer cannot make self admin');

r = await call('/rest/v1/kitchens', { token: cook.token, method: 'POST', headers: rep,
  body: { owner_id: cook.id, name: 'مطبخ أم سليم', town: 'الناصرة', delivers: true, delivery_fee_agorot: 1000 } });
ok(r.status === 201, 'cook creates kitchen');
const kitchen = r.json[0];
r = await call('/rest/v1/kitchen_private', { token: cook.token, method: 'POST', body: { kitchen_id: kitchen.id, address: 'حي الصفافرة، بيت 12' } });
ok(r.status === 201, 'cook saves private address');

r = await call('/rest/v1/dishes', { token: cook.token, method: 'POST', headers: rep,
  body: { kitchen_id: kitchen.id, name: 'مقلوبة', price_agorot: 4500, allergens: ['tree_nuts'], allergens_confirmed_at: new Date().toISOString() } });
ok(r.status === 201 && r.json[0].allergens_confirmed_at, 'cook adds a confirmed dish');
const dish = r.json[0];
const today = sql(`select public.il_today()`);
r = await rpc('set_dish_day', cook.token, { p_dish_id: dish.id, p_day: today, p_portions_total: 2 });
ok(r.status === 200 && r.json.portions_left === 2, 'cook publishes 2 portions for today');

r = await call('/rest/v1/dishes?select=id', { token: cust.token });
ok(r.json.length === 0, 'pending kitchen hidden from customer');
r = await rpc('admin_set_kitchen_status', admin.token, { p_kitchen_id: kitchen.id, p_status: 'approved' });
ok(r.status === 200, 'admin approves kitchen');
r = await call('/rest/v1/dishes?select=id,dish_days(portions_left)', { token: ANON });
ok(r.json.length === 1, 'guest (anon) can browse the approved menu');

const key = crypto.randomUUID();
const items = [{ dish_id: dish.id, qty: 2 }];
r = await rpc('place_order', cust.token, { p_kitchen_id: kitchen.id, p_for_day: today, p_fulfilment: 'pickup', p_items: items, p_idempotency_key: key });
ok(r.status === 200 && r.json.total_agorot === 9000, 'customer orders 2 portions (90 NIS)');
const order = r.json;
r = await rpc('place_order', cust.token, { p_kitchen_id: kitchen.id, p_for_day: today, p_fulfilment: 'pickup', p_items: items, p_idempotency_key: key });
ok(r.json.id === order.id, 'retry is idempotent');
r = await rpc('place_order', cust.token, { p_kitchen_id: kitchen.id, p_for_day: today, p_fulfilment: 'pickup', p_items: [{ dish_id: dish.id, qty: 1 }], p_idempotency_key: crypto.randomUUID() });
ok(r.status >= 400 && String(r.json.message).includes('LOKMA_SOLD_OUT'), 'sold out is reported with LOKMA_SOLD_OUT');

r = await rpc('get_pickup_address', cust.token, { p_order_id: order.id });
ok(r.json === null, 'address hidden before acceptance');
r = await rpc('set_order_status', cook.token, { p_order_id: order.id, p_to: 'accepted' });
ok(r.status === 200 && r.json.status === 'accepted', 'cook accepts');
r = await rpc('get_pickup_address', cust.token, { p_order_id: order.id });
ok(r.json === 'حي الصفافرة، بيت 12', 'address revealed after acceptance');

r = await call('/rest/v1/messages', { token: cust.token, method: 'POST', body: { order_id: order.id, body: 'متى جاهز؟' } });
ok(r.status === 201, 'customer sends chat message');
r = await call('/rest/v1/messages?select=body', { token: cook.token });
ok(r.json.length === 1, 'cook receives chat message');

// Storage: cook can upload into own kitchen folder only.
const png = Uint8Array.from(Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==', 'base64'));
r = await call(`/storage/v1/object/photos/${kitchen.id}/test.png`, { token: cook.token, method: 'POST', body: png, headers: { 'Content-Type': 'image/png' } });
ok(r.status === 200, 'cook uploads photo into own kitchen folder');
r = await call(`/storage/v1/object/photos/${kitchen.id}/evil.png`, { token: cust.token, method: 'POST', body: png, headers: { 'Content-Type': 'image/png' } });
ok(r.status >= 400, "customer cannot upload into someone else's kitchen folder");
const pub = await fetch(`${API}/storage/v1/object/public/photos/${kitchen.id}/test.png`);
ok(pub.status === 200, 'dish photos are publicly readable');

console.log(`\nALL ${passed} SMOKE CHECKS PASSED against ${API}`);
