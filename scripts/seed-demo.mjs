// Seeds DEMO kitchens and dishes (with real photos) into the LOCAL Supabase stack,
// so the app looks like it will in real use. Safe to run again: it replaces the demo data.
// Refuses to run against anything other than a local stack.
// Usage: node scripts/seed-demo.mjs   (photos come from scripts/fetch-demo-photos.mjs)
import { execSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const env = JSON.parse(execSync('npx -y supabase@latest status -o json', { encoding: 'utf8' }));
const API = env.API_URL;
const KEY = env.SERVICE_ROLE_KEY;
if (!/^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?$/.test(API)) {
  throw new Error(`Refusing to seed demo data into ${API}: local stack only.`);
}
const photos = join(dirname(fileURLToPath(import.meta.url)), 'demo-photos');

async function call(path, { method = 'GET', body, headers = {} } = {}) {
  const res = await fetch(`${API}${path}`, {
    method,
    headers: {
      apikey: KEY,
      Authorization: `Bearer ${KEY}`,
      ...(body instanceof Uint8Array ? {} : { 'Content-Type': 'application/json' }),
      ...headers,
    },
    body: body === undefined ? undefined : body instanceof Uint8Array ? body : JSON.stringify(body),
  });
  const text = await res.text();
  const json = text ? JSON.parse(text) : null;
  if (!res.ok) throw new Error(`${method} ${path}: ${res.status} ${text}`);
  return json;
}
const rep = { Prefer: 'return=representation' };

// Days in Israel time, like the server's il_today().
const ilDay = (offset) => {
  const d = new Date(Date.now() + offset * 86400000);
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Jerusalem' }).format(d);
};

const demo = [
  {
    phone: '972500000101',
    cook: 'أم جريس',
    kitchen: {
      name: 'مطبخ أم جريس',
      bio: 'أكل بيتي فلسطيني من مطبخ ستّي، كل يوم طبخة طازة.',
      delivers: true,
      delivery_fee_agorot: 1500,
      rating_avg: 4.8,
      rating_count: 37,
    },
    address: 'الناصرة، حي الصفافرة',
    dishes: [
      {
        photo: 'maqluba', name: 'مقلوبة دجاج مع باذنجان وقرنبيط', price: 5500,
        description: 'رز مع دجاج وباذنجان وقرنبيط مقلي، مقلوبة بالطنجرة وعليها لوز وصنوبر محمّص. بتكفي شخصين.',
        ingredients: 'رز، دجاج، باذنجان، قرنبيط، بصل، لوز، صنوبر، بهارات',
        tags: ['chicken', 'traditional', 'hearty'], allergens: ['tree_nuts'], portions: [8, 6, 0, 8, 10, 6, 8],
      },
      {
        photo: 'musakhan', name: 'مسخّن بالطابون', price: 6000,
        description: 'خبز طابون مع بصل بالسماق وزيت زيتون، ودجاج محمّر من فوق.',
        ingredients: 'خبز طابون، دجاج، بصل، سماق، زيت زيتون، صنوبر',
        tags: ['chicken', 'traditional', 'hearty'], allergens: ['gluten', 'tree_nuts'], portions: [2, 5, 5, 0, 5, 5, 6],
      },
      {
        photo: 'warak_enab', name: 'ملفوف محشي رز ولحمة', price: 4500,
        description: 'ورق ملفوف محشي رز ولحمة مفرومة، مطبوخ بالثوم والليمون. حوالي 20 حبة.',
        ingredients: 'ملفوف، رز، لحمة عجل مفرومة، ثوم، ليمون، نعنع ناشف',
        tags: ['meat', 'traditional'], allergens: [], portions: [6, 0, 6, 6, 0, 6, 6],
      },
      {
        photo: 'fattoush', name: 'فتوش', price: 2500,
        description: 'سلطة خضرا طازة مع خبز محمّص ودبس رمان وسماق.',
        ingredients: 'خس، بندورة، خيار، فجل، بقدونس، نعنع، خبز محمّص، سماق، دبس رمان، زيت زيتون',
        tags: ['vegan', 'vegetarian', 'light', 'healthy'], allergens: ['gluten'], portions: [10, 10, 10, 10, 10, 10, 10],
      },
    ],
  },
  {
    phone: '972500000102',
    cook: 'هالة',
    kitchen: {
      name: 'بيت الستّ هالة',
      bio: 'طبخ صحي وبيتي، بزيت زيتون من أرضنا.',
      delivers: false,
      delivery_fee_agorot: 0,
      rating_avg: 4.6,
      rating_count: 21,
    },
    address: 'الناصرة، حي بئر الأمير',
    dishes: [
      {
        photo: 'mujaddara', name: 'مجدّرة مع بصل مقرمش', price: 3000,
        description: 'عدس ورز (أو برغل) مع بصل مقلي مقرمش. بتنطلب مع لبن أو سلطة.',
        ingredients: 'عدس، رز، بصل، زيت زيتون، كمّون',
        tags: ['vegan', 'vegetarian', 'traditional', 'healthy'], allergens: [], portions: [8, 8, 8, 8, 8, 8, 8],
      },
      {
        photo: 'lentil_soup', name: 'شوربة عدس', price: 2000,
        description: 'شوربة عدس أحمر بالكمّون والليمون، دافية وخفيفة.',
        ingredients: 'عدس أحمر، بصل، جزر، كمّون، ليمون، زيت زيتون',
        tags: ['vegan', 'vegetarian', 'light', 'healthy'], allergens: [], portions: [12, 12, 12, 12, 12, 12, 12],
      },
      {
        photo: 'maftoul', name: 'مفتول بالدجاج والحمّص', price: 5000,
        description: 'مفتول بيتي مع دجاج وحمّص وبصل، ومرقة على جنب.',
        ingredients: 'مفتول (قمح)، دجاج، حمّص، بصل، كراوية، بهارات',
        tags: ['chicken', 'traditional', 'hearty'], allergens: ['gluten'], portions: [0, 5, 5, 5, 0, 5, 5],
      },
      {
        photo: 'kubbeh', name: 'كبّة مقلية (12 حبة)', price: 4000,
        description: 'كبّة برغل محشية لحمة وبصل وصنوبر، مقلية ومقرمشة.',
        ingredients: 'برغل، لحمة عجل، بصل، صنوبر، بهارات',
        tags: ['meat', 'traditional'], allergens: ['gluten', 'tree_nuts'], portions: [3, 6, 6, 6, 6, 6, 6],
      },
    ],
  },
  {
    phone: '972500000103',
    cook: 'سما',
    kitchen: {
      name: 'حلويات ومعجنات سما',
      bio: 'معجنات وحلو بيتي، بنخبز الصبح بكير.',
      delivers: true,
      delivery_fee_agorot: 1000,
      rating_avg: 4.9,
      rating_count: 52,
    },
    address: 'الناصرة، حي الخانوق',
    dishes: [
      {
        photo: 'knafeh', name: 'كنافة نابلسية بالجبنة', price: 3500,
        description: 'كنافة ناعمة بالجبنة النابلسية، قطر وفستق حلبي. صينية صغيرة لـ4.',
        ingredients: 'عجينة كنافة، جبنة نابلسية، سمنة، قطر، فستق حلبي',
        tags: ['sweet', 'vegetarian', 'traditional'], allergens: ['gluten', 'dairy', 'tree_nuts'], portions: [4, 4, 4, 4, 4, 4, 4],
      },
      {
        photo: 'fatayer', name: 'فطاير سبانخ (6 حبات)', price: 2500,
        description: 'فطاير محشية سبانخ وبصل وسماق وليمون.',
        ingredients: 'طحين، سبانخ، بصل، سماق، ليمون، زيت زيتون',
        tags: ['vegan', 'vegetarian', 'light'], allergens: ['gluten'], portions: [10, 10, 10, 10, 10, 10, 10],
      },
    ],
  },
];

// Users that already exist, by phone.
const existing = new Map();
for (let page = 1; ; page++) {
  const { users } = await call(`/auth/v1/admin/users?page=${page}&per_page=200`);
  for (const u of users) existing.set(u.phone, u.id);
  if (users.length < 200) break;
}

let dishCount = 0;
for (const cook of demo) {
  let userId = existing.get(cook.phone);
  if (!userId) {
    const u = await call('/auth/v1/admin/users', { method: 'POST', body: { phone: cook.phone, phone_confirm: true } });
    userId = u.id;
  }
  await call(`/rest/v1/profiles?id=eq.${userId}`, { method: 'PATCH', body: { full_name: cook.cook, town: 'الناصرة' } });

  // Start each cook's kitchen fresh (orders would block this; demo kitchens have none unless you made some).
  await call(`/rest/v1/kitchens?owner_id=eq.${userId}`, { method: 'DELETE' });
  const [k] = await call('/rest/v1/kitchens', {
    method: 'POST', headers: rep,
    body: { owner_id: userId, town: 'الناصرة', status: 'approved', ...cook.kitchen },
  });
  await call('/rest/v1/kitchen_private', { method: 'POST', body: { kitchen_id: k.id, address: cook.address } });

  for (const d of cook.dishes) {
    const path = `${k.id}/${d.photo}.jpg`;
    await call(`/storage/v1/object/photos/${path}`, {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg', 'x-upsert': 'true' },
      body: new Uint8Array(readFileSync(join(photos, `${d.photo}.jpg`))),
    });
    const [dish] = await call('/rest/v1/dishes', {
      method: 'POST', headers: rep,
      body: {
        kitchen_id: k.id, name: d.name, description: d.description, ingredients: d.ingredients,
        price_agorot: d.price, tags: d.tags, allergens: d.allergens,
        allergens_confirmed_at: new Date().toISOString(), photo_path: path,
      },
    });
    await call('/rest/v1/dish_days', {
      method: 'POST',
      body: d.portions.map((n, i) => ({ dish_id: dish.id, day: ilDay(i), portions_total: n, portions_left: n })),
    });
    dishCount++;
  }
  console.log(`ok   ${cook.kitchen.name}: ${cook.dishes.length} dishes`);
}

// The integration tests leave timestamped dishes behind ("مقلوبة 1764…"); hide them from the demo menu.
const hidden = await call('/rest/v1/dishes?name=match.%5B0-9%5D%7B10%2C%7D%24&is_active=eq.true', {
  method: 'PATCH', headers: rep, body: { is_active: false },
});
console.log(`done: ${demo.length} kitchens, ${dishCount} dishes with photos; hid ${hidden.length} test dishes.`);
