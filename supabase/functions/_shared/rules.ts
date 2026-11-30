// Deterministic logic shared by the AI function. It is used:
//  1) as the fallback when Gemini is unavailable (no key, timeout, quota), and
//  2) as a safety net on top of Gemini (allergen exclusions are always unioned in,
//     prices clamped, enums validated). Safety never depends on the model.

export const TAGS = [
  "light", "healthy", "vegetarian", "vegan", "sweet", "hearty",
  "meat", "chicken", "fish", "traditional", "spicy",
] as const;
export type Tag = typeof TAGS[number];

export const ALLERGENS = [
  "gluten", "dairy", "eggs", "fish", "shellfish", "peanuts",
  "tree_nuts", "soy", "sesame", "celery", "mustard", "sulphites",
] as const;
export type Allergen = typeof ALLERGENS[number];

export interface Intent {
  maxPriceAgorot?: number;
  tags: Tag[];
  excludeAllergens: Allergen[];
  keywords: string[];
}

export interface MenuRow {
  dish_id: string;
  name: string;
  description: string;
  ingredients: string;
  price_agorot: number;
  tags: Tag[];
  allergens: Allergen[];
  portions_left: number;
  kitchen_id: string;
  kitchen_rating: number;
}

export type Reason =
  | { code: "price"; value: number }
  | { code: "tag"; value: Tag }
  | { code: "without"; value: Allergen }
  | { code: "keyword"; value: string }
  | { code: "taste"; value: Tag }
  | { code: "kitchen_again" }
  | { code: "top_rated" };

export interface Ranked {
  dish_id: string;
  score: number;
  reasons: Reason[];
}

const AR_DIGITS = "٠١٢٣٤٥٦٧٨٩";
const FA_DIGITS = "۰۱۲۳۴۵۶۷۸۹";

export function normalize(s: string): string {
  let out = "";
  for (const ch of s) {
    const a = AR_DIGITS.indexOf(ch);
    const f = FA_DIGITS.indexOf(ch);
    out += a >= 0 ? String(a) : f >= 0 ? String(f) : ch;
  }
  // Strip Arabic diacritics and tatweel, unify alef/yeh/teh-marbuta forms.
  return out
    .toLowerCase()
    .replace(/[ً-ْـ]/g, "")
    .replace(/[أإآ]/g, "ا")
    .replace(/ى/g, "ي")
    .replace(/ة/g, "ه");
}

const TAG_WORDS: Record<Tag, string[]> = {
  light: ["خفيف", "لايت", "light", "קליל", "קל"],
  healthy: ["صحي", "دايت", "رجيم", "healthy", "diet", "בריא", "דיאט"],
  vegetarian: ["نباتي", "بدون لحم", "vegetarian", "veggie", "צמחוני"],
  vegan: ["فيجن", "نباتي صرف", "vegan", "טבעוני"],
  sweet: ["حلو", "حلويات", "تحليه", "sweet", "dessert", "מתוק", "קינוח"],
  hearty: ["مشبع", "جوعان", "جوعانه", "دسم", "hearty", "filling", "משביע", "רעב"],
  meat: ["لحمه", "لحم", "meat", "beef", "בשר"],
  chicken: ["جاج", "دجاج", "chicken", "עוף"],
  fish: ["سمك", "fish", "דג", "דגים"],
  traditional: ["بلدي", "تراثي", "ستي", "سيتي", "زي اكل امي", "traditional", "homestyle", "מסורתי", "ביתי"],
  spicy: ["حار", "حراق", "spicy", "hot", "חריף"],
};

// Words naming an allergen, in the three languages (normalized forms).
const ALLERGEN_WORDS: Record<Allergen, string[]> = {
  gluten: ["غلوتين", "جلوتين", "قمح", "gluten", "wheat", "גלוטן", "חיטה"],
  dairy: ["حليب", "لاكتوز", "البان", "dairy", "milk", "lactose", "חלב", "לקטוז"],
  eggs: ["بيض", "egg", "ביצה", "ביצים"],
  fish: ["سمك", "fish", "דג"],
  shellfish: ["قريدس", "جمبري", "shellfish", "shrimp", "פירות ים", "שרימפס"],
  peanuts: ["فستق عبيد", "فول سوداني", "peanut", "בוטנים"],
  tree_nuts: ["مكسرات", "لوز", "جوز", "صنوبر", "فستق", "كاجو", "nuts", "almond", "walnut", "pine nut", "אגוזים", "שקדים", "צנובר"],
  soy: ["صويا", "soy", "סויה"],
  sesame: ["سمسم", "طحينه", "sesame", "tahini", "שומשום", "טחינה"],
  celery: ["كرفس", "celery", "סלרי"],
  mustard: ["خردل", "mustard", "חרדל"],
  sulphites: ["كبريتيت", "sulphite", "sulfite", "סולפיט"],
};

// Ingredient words that imply an allergen (for the cook's draft suggestions).
const INGREDIENT_ALLERGENS: Record<Allergen, string[]> = {
  gluten: [...ALLERGEN_WORDS.gluten, "طحين", "عجين", "فطاير", "فطيره", "كبه", "برغل", "خبز", "معكرونه", "مكرونه", "كنافه", "معمول", "فريكه", "شعيريه", "مناقيش", "سمبوسك", "سميد", "flour", "bread", "bulgur", "pasta", "קמח", "לחם", "בורגול"],
  dairy: [...ALLERGEN_WORDS.dairy, "لبن", "جبنه", "جبن", "زبده", "سمنه", "لبنه", "قشطه", "شاكريه", "منسف", "cheese", "butter", "yogurt", "cream", "גבינה", "חמאה", "יוגורט", "שמנת"],
  eggs: [...ALLERGEN_WORDS.eggs, "عجه", "كيك", "cake", "עוגה"],
  fish: [...ALLERGEN_WORDS.fish, "سردين", "تونه", "tuna", "טונה"],
  shellfish: ALLERGEN_WORDS.shellfish,
  peanuts: ALLERGEN_WORDS.peanuts,
  tree_nuts: ALLERGEN_WORDS.tree_nuts,
  soy: ALLERGEN_WORDS.soy,
  sesame: [...ALLERGEN_WORDS.sesame, "حمص", "hummus", "חומוס"],
  celery: ALLERGEN_WORDS.celery,
  mustard: ALLERGEN_WORDS.mustard,
  sulphites: ALLERGEN_WORDS.sulphites,
};

const AVOID_CUES = ["بدون", "بلا", "حساسيه", "ما بقدر", "ممنوع", "without", "no ", "free", "allerg", "ללא", "בלי", "אלרגי"];
const PRICE_CUES = ["اقل", "تحت", "لحد", "ب", "شيكل", "₪", "nis", "under", "less", "below", "max", "up to", "עד", "פחות", "מתחת", "ש\"ח", "שקל"];

/** Rule-based understanding of a free-text food request (ar / he / en). */
export function parseQueryRules(query: string): Intent {
  const s = normalize(query);
  const intent: Intent = { tags: [], excludeAllergens: [], keywords: [] };

  const num = s.match(/(\d{1,4})/);
  if (num && PRICE_CUES.some((c) => s.includes(c))) {
    const v = parseInt(num[1], 10);
    if (v >= 5 && v <= 1000) intent.maxPriceAgorot = v * 100;
  }

  const meatless = /بدون لحم|without meat|no meat|בלי בשר/.test(s);
  for (const tag of TAGS) {
    if (tag === "meat" && meatless) continue;
    if (TAG_WORDS[tag].some((w) => s.includes(normalize(w)))) intent.tags.push(tag);
  }
  if (meatless && !intent.tags.includes("vegetarian")) intent.tags.push("vegetarian");

  if (AVOID_CUES.some((c) => s.includes(c))) {
    for (const a of ALLERGENS) {
      if (ALLERGEN_WORDS[a].some((w) => s.includes(normalize(w)))) intent.excludeAllergens.push(a);
    }
    // "nuts" in everyday speech covers peanuts too: be conservative.
    if (intent.excludeAllergens.includes("tree_nuts") && !intent.excludeAllergens.includes("peanuts")) {
      intent.excludeAllergens.push("peanuts");
    }
  }
  return intent;
}

/** Combines the model's reading with the rules. Exclusions are always unioned (safety). */
export function mergeIntents(ai: Partial<Intent> | null, rules: Intent): Intent {
  if (!ai) return rules;
  const tags = new Set<Tag>([...(ai.tags ?? []).filter(isTag), ...rules.tags]);
  const exclude = new Set<Allergen>([...(ai.excludeAllergens ?? []).filter(isAllergen), ...rules.excludeAllergens]);
  if (exclude.has("tree_nuts")) exclude.add("peanuts");
  const price = validPrice(ai.maxPriceAgorot) ?? rules.maxPriceAgorot;
  const keywords = (ai.keywords ?? []).filter((k) => typeof k === "string" && k.trim().length >= 2).slice(0, 5);
  return { maxPriceAgorot: price, tags: [...tags], excludeAllergens: [...exclude], keywords };
}

export const isTag = (x: unknown): x is Tag => typeof x === "string" && (TAGS as readonly string[]).includes(x);
export const isAllergen = (x: unknown): x is Allergen =>
  typeof x === "string" && (ALLERGENS as readonly string[]).includes(x);

function validPrice(v: unknown): number | undefined {
  return typeof v === "number" && v >= 500 && v <= 100000 ? Math.round(v) : undefined;
}

/** Hard filters (price, allergens, sold out) then ranking with explainable reasons. */
export function rankMenu(intent: Intent, rows: MenuRow[], limit = 20): Ranked[] {
  const out: Ranked[] = [];
  const kws = intent.keywords.map(normalize);
  for (const r of rows) {
    if (r.portions_left <= 0) continue;
    if (intent.maxPriceAgorot !== undefined && r.price_agorot > intent.maxPriceAgorot) continue;
    if (r.allergens.some((a) => intent.excludeAllergens.includes(a))) continue;

    const matchedTags = r.tags.filter((t) => intent.tags.includes(t));
    const text = normalize(`${r.name} ${r.description} ${r.ingredients}`);
    const matchedKw = kws.filter((k) => text.includes(k));
    const wantsSomething = intent.tags.length > 0 || kws.length > 0;
    if (wantsSomething && matchedTags.length === 0 && matchedKw.length === 0) continue;

    const reasons: Reason[] = [];
    if (intent.maxPriceAgorot !== undefined) reasons.push({ code: "price", value: r.price_agorot });
    for (const t of matchedTags) reasons.push({ code: "tag", value: t });
    for (const k of matchedKw.slice(0, 2)) reasons.push({ code: "keyword", value: k });
    for (const a of intent.excludeAllergens) {
      if (a !== "peanuts" || !intent.excludeAllergens.includes("tree_nuts")) reasons.push({ code: "without", value: a });
    }
    const score = matchedTags.length * 10 + matchedKw.length * 8 + r.kitchen_rating - r.price_agorot / 2000;
    out.push({ dish_id: r.dish_id, score, reasons });
  }
  return out.sort((a, b) => b.score - a.score).slice(0, limit);
}

/** "For you": taste from past orders' tags and kitchens; top-rated otherwise. */
export function recommend(
  rows: MenuRow[],
  pastTags: Tag[],
  pastKitchens: string[],
  limit = 6,
): Ranked[] {
  const counts = new Map<Tag, number>();
  for (const t of pastTags) counts.set(t, (counts.get(t) ?? 0) + 1);
  const out: Ranked[] = [];
  for (const r of rows) {
    if (r.portions_left <= 0) continue;
    const reasons: Reason[] = [];
    let score = r.kitchen_rating;
    if (pastKitchens.includes(r.kitchen_id)) {
      reasons.push({ code: "kitchen_again" });
      score += 6;
    }
    const best = r.tags
      .filter((t) => counts.has(t) && t !== "light")
      .sort((a, b) => (counts.get(b) ?? 0) - (counts.get(a) ?? 0))[0];
    if (best) {
      reasons.push({ code: "taste", value: best });
      score += 4 + (counts.get(best) ?? 0);
    }
    if (reasons.length === 0 && r.kitchen_rating >= 4.7) reasons.push({ code: "top_rated" });
    if (reasons.length === 0) continue;
    out.push({ dish_id: r.dish_id, score, reasons });
  }
  return out.sort((a, b) => b.score - a.score).slice(0, limit);
}

export interface DraftOut {
  description: string;
  tags: Tag[];
  allergens: Allergen[];
  priceLowAgorot: number;
  priceHighAgorot: number;
}

/** Allergens implied by the dish name / ingredient words. A suggestion only; the cook confirms. */
export function suggestAllergens(text: string): Allergen[] {
  const s = normalize(text);
  return ALLERGENS.filter((a) => INGREDIENT_ALLERGENS[a].some((w) => s.includes(normalize(w))));
}

const CATEGORY = [
  { words: ["حلو", "كنافه", "معمول", "كيك", "قطايف", "بسبوسه", "هريسه", "مهلبيه", "sweet", "cake", "dessert", "עוגה", "קינוח"], tags: ["sweet"] as Tag[], low: 2500, high: 4500 },
  { words: ["لحمه", "لحم", "منسف", "مقلوبه", "محشي", "ورق", "كبه", "جاج", "دجاج", "مسخن", "فريكه", "meat", "chicken", "בשר", "עוף"], tags: ["hearty"] as Tag[], low: 4500, high: 6000 },
  { words: ["سلطه", "شوربه", "فتوش", "حمص", "خضار", "مجدره", "تبوله", "salad", "soup", "סלט", "מרק"], tags: ["light", "healthy"] as Tag[], low: 2000, high: 3500 },
];

/** Fallback draft for a new dish: template description + category price range. */
export function draftRules(name: string, notes: string, locale: string, marketMedianAgorot?: number): DraftOut {
  const s = normalize(`${name} ${notes}`);
  const cat = CATEGORY.find((c) => c.words.some((w) => s.includes(normalize(w))));
  let low = cat?.low ?? 3000;
  let high = cat?.high ?? 4500;
  if (marketMedianAgorot && marketMedianAgorot >= 1000 && marketMedianAgorot <= 30000) {
    low = Math.round((marketMedianAgorot * 0.85) / 100) * 100;
    high = Math.round((marketMedianAgorot * 1.15) / 100) * 100;
  }
  const tags = new Set<Tag>(cat?.tags ?? []);
  tags.add("traditional");
  const extra = notes.trim();
  const description =
    locale === "he"
      ? `${name} ביתי, מבושל כמו שצריך${extra ? `, ${extra}` : ""}. מוכן טרי ביום ההזמנה ובכמות מוגבלת.`
      : locale === "en"
      ? `Home-made ${name}, cooked the proper way${extra ? `, ${extra}` : ""}. Made fresh on the day, in limited portions.`
      : `${name} بيتي مطبوخ على أصوله${extra ? `، ${extra}` : ""}. بيتحضّر طازة يوم الطلب وبكمية محدودة، بنفس الطعمة اللي بتطبخيها لعيلتك.`;
  return {
    description,
    tags: [...tags],
    allergens: suggestAllergens(`${name} ${notes}`),
    priceLowAgorot: low,
    priceHighAgorot: high,
  };
}

/** Keeps a price range sane whatever the model said. */
export function clampRange(low: number, high: number, fallback: DraftOut): [number, number] {
  const ok = (v: number) => Number.isFinite(v) && v >= 500 && v <= 30000;
  if (!ok(low) || !ok(high) || low > high || high > low * 2.5) {
    return [fallback.priceLowAgorot, fallback.priceHighAgorot];
  }
  return [Math.round(low / 100) * 100, Math.round(high / 100) * 100];
}

export interface StatRow {
  dish_id: string;
  dish_name: string;
  weekday: number; // ISO: 1 = Monday .. 7 = Sunday
  days_cooked: number;
  portions_sold: number;
  portions_made: number;
}

export interface ForecastRow {
  dish_id: string;
  dish_name: string;
  suggested: number;
  basis: "weekday" | "overall";
  avg_sold: number;
  avg_leftover: number;
  confidence: "low" | "medium" | "high";
}

/** Portions to cook for [weekday]: average sold on that weekday (or overall), +10% buffer. */
export function forecast(stats: StatRow[], weekday: number): ForecastRow[] {
  const byDish = new Map<string, StatRow[]>();
  for (const r of stats) byDish.set(r.dish_id, [...(byDish.get(r.dish_id) ?? []), r]);
  const out: ForecastRow[] = [];
  for (const [dishId, rows] of byDish) {
    const same = rows.find((r) => r.weekday === weekday && r.days_cooked > 0);
    const totalDays = rows.reduce((s, r) => s + r.days_cooked, 0);
    const src = same
      ? { days: same.days_cooked, sold: same.portions_sold, made: same.portions_made, basis: "weekday" as const }
      : {
        days: totalDays,
        sold: rows.reduce((s, r) => s + r.portions_sold, 0),
        made: rows.reduce((s, r) => s + r.portions_made, 0),
        basis: "overall" as const,
      };
    if (src.days === 0) continue;
    const avgSold = src.sold / src.days;
    const avgLeft = (src.made - src.sold) / src.days;
    out.push({
      dish_id: dishId,
      dish_name: rows[0].dish_name,
      suggested: Math.max(1, Math.ceil(avgSold * 1.1)),
      basis: src.basis,
      avg_sold: Math.round(avgSold * 10) / 10,
      avg_leftover: Math.round(avgLeft * 10) / 10,
      confidence: totalDays >= 8 ? "high" : totalDays >= 3 ? "medium" : "low",
    });
  }
  return out.sort((a, b) => b.suggested - a.suggested);
}
