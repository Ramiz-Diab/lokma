// Downloads freely licensed food photos from Wikimedia Commons for the DEMO data
// (scripts/seed-demo.mjs). Real kitchens always upload their own photos.
// Usage: node scripts/fetch-demo-photos.mjs [stem ...]
//   no args  → fetch every photo that is missing
//   stems    → (re)fetch just those, skipping the photo they had before
// Output: scripts/demo-photos/<stem>.jpg, credits.json and CREDITS.md
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const out = join(dirname(fileURLToPath(import.meta.url)), 'demo-photos');
mkdirSync(out, { recursive: true });
const UA = 'LokmaDemoSeeder/1.0 (local development script)';

// file stem → Commons search terms (first good match wins)
const wanted = {
  maqluba: ['Maqluba rice dish', 'Maqloubeh', 'Makloubeh', 'Maqluba Palestinian'],
  mujaddara: ['Mujaddara', 'Mujaddara lentils rice'],
  warak_enab: ['Stuffed grape leaves', 'Warak enab', 'Dolma grape leaves'],
  lentil_soup: ['Lentil soup', 'Red lentil soup'],
  knafeh: ['Knafeh', 'Kunafa'],
  fattoush: ['Fattoush'],
  musakhan: ['Musakhan'],
  kubbeh: ['Kibbeh plate', 'Kubbeh', 'Kibbeh Lebanese'],
  fatayer: ['Fatayer spinach', 'Fatayer'],
  maftoul: ['Maftoul', 'Moghrabieh'],
};
const okLicense = /^(cc0|public domain|pd|cc by(-sa)? [0-9.]+)/i;
const skipTitles = /malta|qrendi|cliff/i;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const strip = (s) => (s || '').replace(/<[^>]+>/g, '').replace(/\s+/g, ' ').trim();

const only = process.argv.slice(2);
const creditsFile = join(out, 'credits.json');
const saved = existsSync(creditsFile) ? JSON.parse(readFileSync(creditsFile, 'utf8')) : {};

async function api(params) {
  const u = new URL('https://commons.wikimedia.org/w/api.php');
  for (const [k, v] of Object.entries({ format: 'json', origin: '*', ...params })) u.searchParams.set(k, v);
  for (let attempt = 0; ; attempt++) {
    await sleep(1500); // Be gentle with Wikimedia's API.
    const r = await fetch(u, { headers: { 'User-Agent': UA } });
    if (r.status === 429 && attempt < 5) { await sleep(10000 * (attempt + 1)); continue; }
    if (!r.ok) throw new Error(`${r.status} ${u}`);
    return r.json();
  }
}

for (const [stem, terms] of Object.entries(wanted)) {
  const file = join(out, `${stem}.jpg`);
  if (only.length ? !only.includes(stem) : existsSync(file) && saved[stem]) continue;
  const previous = only.includes(stem) ? saved[stem]?.title : undefined;
  let done = false;
  for (const term of terms) {
    const j = await api({
      action: 'query', generator: 'search', gsrsearch: `${term} filetype:bitmap`, gsrnamespace: '6', gsrlimit: '12',
      prop: 'imageinfo', iiprop: 'url|extmetadata|size|mime', iiurlwidth: '900',
    });
    const pages = Object.values(j.query?.pages ?? {}).sort((a, b) => a.index - b.index);
    for (const p of pages) {
      const ii = p.imageinfo?.[0];
      const m = ii?.extmetadata ?? {};
      const lic = strip(m.LicenseShortName?.value);
      if (!ii || ii.mime !== 'image/jpeg' || ii.width < 700 || !okLicense.test(lic)) continue;
      if (skipTitles.test(p.title) || p.title === previous) continue;
      const img = await fetch(ii.thumburl, { headers: { 'User-Agent': UA } });
      if (!img.ok) continue;
      writeFileSync(file, Buffer.from(await img.arrayBuffer()));
      saved[stem] = { title: p.title, url: ii.descriptionurl, artist: strip(m.Artist?.value) || 'unknown', license: lic };
      console.log(`ok   ${stem} ← ${p.title} (${lic})`);
      done = true;
      break;
    }
    if (done) break;
  }
  if (!done) console.log(`MISS ${stem}`);
}

writeFileSync(creditsFile, JSON.stringify(saved, null, 2) + '\n');
const md = ['# Demo photo credits', '', 'Photos from Wikimedia Commons, used under their licenses. Demo data only.', ''];
for (const [stem, c] of Object.entries(saved)) md.push(`- **${stem}.jpg**: [${c.title}](${c.url}) by ${c.artist}, ${c.license}`);
writeFileSync(join(out, 'CREDITS.md'), md.join('\n') + '\n');
