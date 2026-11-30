// AI endpoint smoke test against the LOCAL stack (`npx supabase start` + `npx supabase functions serve`).
// Works with or without GEMINI_API_KEY: without it, every action must fall back to rules (ai:false).
// Run scripts/smoke.mjs first (it creates the approved test kitchen).
// Usage: node scripts/ai-smoke.mjs
import { execSync } from 'node:child_process';

const env = JSON.parse(execSync('npx -y supabase@latest status -o json', { encoding: 'utf8' }));
const API = env.API_URL;
const ANON = env.ANON_KEY;

let passed = 0;
const ok = (c, m) => { if (!c) throw new Error(`FAILED: ${m}`); passed++; console.log(`ok - ${m}`); };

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
const ai = (token, body) => call('/functions/v1/ai', { token, method: 'POST', body });

// Wait for the function server.
for (let i = 0; i < 60; i++) {
  try { const r = await fetch(`${API}/functions/v1/ai`, { method: 'OPTIONS' }); if (r.status === 200) break; } catch {}
  await new Promise((x) => setTimeout(x, 1000));
}

const cook = await login('+972500000001', '111111');
const cust = await login('+972500000002', '222222');
const kitchen = (await call(`/rest/v1/kitchens?owner_id=eq.${cook.id}&select=id`, { token: cook.token })).json[0];
ok(kitchen, 'test kitchen exists (run scripts/smoke.mjs first)');
const today = (await call('/rest/v1/rpc/il_today', { token: cook.token, method: 'POST', body: {} })).json;

const now = Date.now();
async function dish(name, price, tags, allergens, extra = {}) {
  const r = await call('/rest/v1/dishes', { token: cook.token, method: 'POST', headers: { Prefer: 'return=representation' },
    body: { kitchen_id: kitchen.id, name, price_agorot: price, tags, allergens, allergens_confirmed_at: new Date().toISOString(), ...extra } });
  const d = r.json[0];
  await call('/rest/v1/rpc/set_dish_day', { token: cook.token, method: 'POST', body: { p_dish_id: d.id, p_day: today, p_portions_total: 5 } });
  return d;
}
const quinoa = await dish(`سلطة كينوا ${now}`, 3400, ['light', 'healthy', 'vegetarian'], ['tree_nuts'], { ingredients: 'كينوا، جوز، رمان' });
const lentil = await dish(`شوربة عدس ${now}`, 2200, ['light', 'healthy', 'vegetarian'], [], { ingredients: 'عدس، جزر' });
const kunafa = await dish(`كنافة ${now}`, 3000, ['sweet', 'traditional'], ['gluten', 'dairy', 'tree_nuts']);
const pricey = await dish(`صدر جاج ${now}`, 5500, ['light', 'healthy', 'chicken'], []);

let r = await ai(cust.token, { action: 'search', query: 'بدي إشي خفيف وصحي بأقل من ٤٠ شيكل', day: today });
ok(r.status === 200, 'search responds');
const ids = r.json.results.map((x) => x.dish_id);
ok(ids.includes(quinoa.id) && ids.includes(lentil.id), 'finds light + healthy dishes under 40 NIS');
ok(!ids.includes(pricey.id), 'drops dishes over budget');
ok(r.json.intent.maxPriceAgorot === 4000, 'understood the budget (Arabic-Indic digits)');
ok(r.json.results.every((x) => x.reasons.some((y) => y.code === 'price')), 'every result explains why');

r = await ai(cust.token, { action: 'search', query: 'حلو بدون مكسرات', day: today });
ok(!r.json.results.some((x) => x.dish_id === kunafa.id), 'allergen exclusion: kunafa (nuts) is never suggested');

r = await ai(ANON, { action: 'search', query: 'משהו מתוק', day: today });
ok(r.status === 200 && r.json.results.some((x) => x.dish_id === kunafa.id), 'guest search in Hebrew works');

r = await ai(cook.token, { action: 'draft', name: 'كبة مقلية', notes: 'برغل ولحمة وصنوبر', locale: 'ar' });
ok(r.status === 200, 'cook gets a draft');
ok(r.json.allergens.includes('gluten') && r.json.allergens.includes('tree_nuts'), 'draft suggests gluten + nuts for kubbeh');
ok(r.json.priceLowAgorot >= 500 && r.json.priceHighAgorot <= 30000 && r.json.priceLowAgorot <= r.json.priceHighAgorot, 'price range is sane');
ok(typeof r.json.description === 'string' && r.json.description.length > 10, 'draft has a description');

r = await ai(cust.token, { action: 'draft', name: 'كبة', notes: '', locale: 'ar' });
ok(r.status === 403, 'only cooks can request drafts');

r = await ai(cust.token, { action: 'explain', dish_id: kunafa.id, locale: 'ar' });
ok(r.status === 200 && 'text' in r.json, 'explain responds (text is null without a model; app shows its template)');

r = await ai(cook.token, { action: 'forecast', locale: 'ar' });
ok(r.status === 200 && Array.isArray(r.json.rows), 'cook forecast responds');

r = await ai(cust.token, { action: 'recommend', day: today });
ok(r.status === 200 && Array.isArray(r.json.results), 'recommendations respond');

r = await ai(cust.token, { action: 'nope' });
ok(r.status === 400, 'unknown action rejected');

const usingModel = r && (await ai(cust.token, { action: 'search', query: 'مقلوبة', day: today })).json.ai;
console.log(`\nALL ${passed} AI CHECKS PASSED (Gemini ${usingModel ? 'ON' : 'OFF → rules fallback'})`);
