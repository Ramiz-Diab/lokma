// Seeds DEMO kitchens and dishes (with real photos), so the app looks like it will in real use.
// Safe to run again: it replaces the demo data.
//
// Local emulators (default):  node scripts/seed-demo.mjs
//   The demo cooks sign in from the login screen's test buttons (cook@lokma.test = Um Jiris).
//
// Real project:  node scripts/seed-demo.mjs --real <service-account-key.json>
//   Writes to the project the key belongs to. No sign-in accounts are created: the demo
//   kitchens have fixed ids (demo-1..3) and `demo: true`. Photos go to Cloudinary when
//   CLOUDINARY_URL is set, otherwise the dishes have no photo.
import { createRequire } from 'node:module';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const require = createRequire(join(here, '../firebase/functions/package.json'));
const realIdx = process.argv.indexOf('--real');
const REAL = realIdx !== -1;
if (!REAL) {
  process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
  process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
  process.env.FIREBASE_STORAGE_EMULATOR_HOST = '127.0.0.1:9199';
}
const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { getStorage } = require('firebase-admin/storage');

let PROJECT = 'demo-lokma'; // "demo-" projects exist only in the emulators
if (REAL) {
  const keyFile = process.argv[realIdx + 1];
  if (!keyFile) throw new Error('usage: node scripts/seed-demo.mjs --real <service-account-key.json>');
  const key = JSON.parse(readFileSync(keyFile, 'utf8'));
  PROJECT = key.project_id;
  initializeApp({ credential: cert(key), projectId: PROJECT });
  console.log(`REAL project: ${PROJECT}`);
} else {
  initializeApp({ projectId: PROJECT, storageBucket: `${PROJECT}.appspot.com` });
}
const db = getFirestore();
const auth = getAuth();
const bucket = REAL ? null : getStorage().bucket();

// CLOUDINARY_URL = cloudinary://<key>:<secret>@<cloud> (real project only).
const cld = /^cloudinary:\/\/([^:]+):([^@]+)@(.+)$/.exec(process.env.CLOUDINARY_URL ?? '');

/** Saves a demo photo and returns the dish's photo_path, or null when there is nowhere to put it. */
async function savePhoto(uid, name) {
  const bytes = readFileSync(join(photos, `${name}.jpg`));
  if (!REAL) {
    const path = `${uid}/${name}.jpg`;
    await bucket.file(`photos/${path}`).save(bytes, { contentType: 'image/jpeg' });
    return path;
  }
  if (!cld) return null;
  const [, apiKey, secret, cloud] = cld;
  const params = { overwrite: 'true', public_id: `photos/${uid}/${name}`, timestamp: Math.floor(Date.now() / 1000) };
  const toSign = Object.keys(params).sort().map((k) => `${k}=${params[k]}`).join('&');
  const form = new FormData();
  for (const [k, v] of Object.entries(params)) form.append(k, String(v));
  form.append('api_key', apiKey);
  form.append('signature', createHash('sha1').update(toSign + secret).digest('hex'));
  form.append('file', new Blob([bytes], { type: 'image/jpeg' }), `${name}.jpg`);
  const res = await fetch(`https://api.cloudinary.com/v1_1/${cloud}/image/upload`, { method: 'POST', body: form });
  if (!res.ok) throw new Error(`cloudinary upload ${name}: ${res.status} ${await res.text()}`);
  return `${uid}/${name}`;
}
const photos = join(here, 'demo-photos');

// Four weeks of past sales, so the cook's "forecast" tab has something to work with (PRD F6).
// Fixed numbers (no randomness): busier at the weekend, a few portions left over some days.
function pastSales(portions) {
  const base = Math.max(...portions, 4);
  const out = {};
  for (let i = 28; i >= 1; i--) {
    const day = ilDay(-i);
    const weekday = new Date(`${day}T12:00:00Z`).getUTCDay(); // 0 = Sunday
    if ((i + base) % 7 === 3) continue; // one day a week without this dish
    const total = base + (weekday === 5 || weekday === 6 ? 2 : 0);
    const left = (i * 3 + base) % 4 === 0 ? 2 : (i % 5 === 0 ? 1 : 0);
    out[day] = { total, left };
  }
  return out;
}

// Days in Israel time, like the server's ilToday().
const ilDay = (offset) => {
  const d = new Date(Date.now() + offset * 86400000);
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Jerusalem' }).format(d);
};

const demo = [
  {
    email: 'cook@lokma.test',
    cook: 'أم جريس',
    kitchen: {
      name: 'مطبخ أم جريس',
      // A rough point (never the address), so the home list shows real distances (PRD F3: old city).
      approx_lat: 32.7046, approx_lng: 35.2985,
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
    email: 'cook2@lokma.test',
    cook: 'هالة',
    kitchen: {
      name: 'بيت الستّ هالة',
      // A rough point (never the address), so the home list shows real distances (PRD F3: east).
      approx_lat: 32.7138, approx_lng: 35.3236,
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
    email: 'cook3@lokma.test',
    cook: 'سما',
    kitchen: {
      name: 'حلويات ومعجنات سما',
      // A rough point (never the address), so the home list shows real distances (PRD F3: south).
      approx_lat: 32.6862, approx_lng: 35.2905,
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

let dishCount = 0;
let photoCount = 0;
for (const [i, cook] of demo.entries()) {
  let uid;
  if (REAL) {
    uid = `demo-${i + 1}`;
  } else {
    try {
      uid = (await auth.getUserByEmail(cook.email)).uid;
    } catch {
      uid = (await auth.createUser({ email: cook.email, emailVerified: true })).uid;
    }
    await db.doc(`profiles/${uid}`).set(
      { full_name: cook.cook, town: 'الناصرة', locale: 'ar', avoid_allergens: [] }, { merge: true });
  }

  // Start each cook's kitchen fresh. A kitchen's id is its owner's uid.
  const old = await db.collection('dishes').where('kitchen_id', '==', uid).get();
  for (const d of old.docs) await d.ref.delete();
  const { address, kitchen } = cook;
  await db.doc(`kitchens/${uid}`).set({
    owner_id: uid, town: 'الناصرة', status: 'approved', photo_path: null, approx_lat: null, approx_lng: null,
    ...(REAL ? { demo: true } : {}), ...kitchen, created_at: FieldValue.serverTimestamp(), updated_at: FieldValue.serverTimestamp(),
  });
  await db.doc(`kitchens/${uid}/private/info`).set({ address, pickup_notes: '' });

  for (const d of cook.dishes) {
    const path = await savePhoto(uid, d.photo);
    if (path) photoCount++;
    const days = { ...pastSales(d.portions), ...Object.fromEntries(d.portions.map((n, i) => [ilDay(i), { total: n, left: n }])) };
    await db.collection('dishes').add({
      kitchen_id: uid, name: d.name, description: d.description, ingredients: d.ingredients,
      price_agorot: d.price, tags: d.tags, allergens: d.allergens, photo_path: path, is_active: true,
      allergens_confirmed_at: FieldValue.serverTimestamp(), kitchen_approved: true, is_public: true,
      days, open_days: Object.keys(days).filter((k) => days[k].total > 0).sort(),
      created_at: FieldValue.serverTimestamp(), updated_at: FieldValue.serverTimestamp(),
    });
    dishCount++;
  }
  console.log(`ok   ${cook.kitchen.name}: ${cook.dishes.length} dishes`);
}

if (REAL) {
  console.log(`done: ${demo.length} demo kitchens, ${dishCount} dishes, ${photoCount} photos in ${PROJECT}.`);
  process.exit(0);
}

// An admin for trying the admin panel: admin@lokma.test (test code 999999).
let adminUid;
try {
  adminUid = (await auth.getUserByEmail('admin@lokma.test')).uid;
} catch {
  adminUid = (await auth.createUser({ email: 'admin@lokma.test', emailVerified: true })).uid;
}
await db.doc(`profiles/${adminUid}`).set(
  { full_name: 'مدير لقمة', town: 'الناصرة', locale: 'ar', avoid_allergens: [], is_admin: true }, { merge: true });

console.log(`done: ${demo.length} kitchens, ${dishCount} dishes with photos, admin@lokma.test is an admin.`);
