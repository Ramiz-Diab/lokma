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
  /** Kinds of dish the customer asked not to get ("بدون جاج"). */
  excludeTags?: Tag[];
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
    .replace(/[ىئ]/g, "ي")
    .replace(/ؤ/g, "و")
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

const ALLERGY_CUES = ["حساسيه", "ما بقدر", "ممنوع", "free", "allerg", "אלרגי"];
const AVOID_CUES = ["بدون", "بلا", "حساسيه", "ما بقدر", "ممنوع", "without", "no ", "free", "allerg", "ללא", "בלי", "אלרגי"];
const escapeRe = (w: string) => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
// Attached prefixes (Arabic "وال/بال/لل", Hebrew ו/ה/ב/ל/כ/מ) and common endings.
// No Hebrew ש prefix: it would read "שקל" (shekel) as "קל" (light).
const PREFIX = "(?:[وف]?(?:ال|بال|لل|[بلك])?|[והבלכמ]{0,2})";
const SUFFIX = "(?:ه|ات|ين|يه|ים|ות|ה|ית|s|y)?";

/** True when [word] appears in [s] as a whole word, not inside another one. */
function hasWord(s: string, word: string): boolean {
  return new RegExp(`(?<![\\p{L}\\p{N}])${PREFIX}${escapeRe(normalize(word))}${SUFFIX}(?![\\p{L}\\p{N}])`, "u").test(s);
}

// Budget: a number right after "up to", or right before a currency word.
// The cue starts a word (after an optional و/ו "and"), so "كباب 12 حبة" or "thunder 50" are no budget.
const PRICE_BEFORE =
  /(?<![\p{L}\p{N}])[وו]?ب?(?:لحد|لغايه|حتي|تحت|اقل من|ب|under|less than|below|max|up to|עד|פחות מ|מתחת ל)[\s-]*₪?\s*(\d{1,4}(?:\.\d{1,2})?)(?!\d|\.\d)/u;
const PRICE_AFTER = /(?<!\d|\d\.)(\d{1,4}(?:\.\d{1,2})?)\s*(?:شيكل|شيقل|شاقل|شواقل|₪|nis|ils|shekel|ש"ח|ש״ח|שח|שקל)/;
// "₪50", "nis 50".
const PRICE_CURRENCY_FIRST = /(?:₪|(?<![\p{L}])(?:nis|ils))\s*(\d{1,4}(?:\.\d{1,2})?)(?!\d|\.\d)/u;

function parsePrice(s: string): number | undefined {
  const m = s.match(PRICE_AFTER) ?? s.match(PRICE_CURRENCY_FIRST) ?? s.match(PRICE_BEFORE);
  const v = m ? parseFloat(m[1]) : 0; // "25.50" is 25.50 ₪, not 50
  return v >= 5 && v <= 1000 ? Math.round(v * 100) : undefined;
}

const tokensOf = (s: string) => s.split(/[^\p{L}\p{N}]+/u).filter(Boolean);

const NEGATIONS = new Set(["بدون", "بلا", "without", "no", "ללא", "בלי"]);
const AND_OR = new Set(["او", "و", "ولا", "or", "and", "או"]);

const isNegation = (w: string) => NEGATIONS.has(w.replace(/^و(?=بدون|بلا)|^ו(?=בלי|ללא)/, ""));
const CATEGORY_WORDS = () => [...Object.values(TAG_WORDS).flat(), ...Object.values(ALLERGEN_WORDS).flat()];

/**
 * Where a name from [words] that starts at t[j] ends, names of several words included
 * ("فول سوداني", "פירות ים"); -1 when none starts there.
 */
function nameEnd(t: string[], j: number, words: string[]): number {
  for (let len = 3; len >= 1; len--) {
    if (j + len > t.length) continue;
    const span = t.slice(j, j + len).join(" ");
    if (words.some((w) => tokensOf(normalize(w)).length === len && hasWord(span, w))) return j + len;
  }
  return -1;
}
const ALLERGEN_NAMES = () => Object.values(ALLERGEN_WORDS).flat();

// "Red meat": refusing it leaves chicken allowed.
const RED = ["احمر", "حمرا", "حمراء", "red", "אדום", "אדומה"].map(normalize);
// Named red meats: refusing one of them leaves chicken allowed too.
const RED_MEATS = ["beef", "lamb", "veal", "بقر", "عجل", "خروف", "غنم", "בקר", "כבש", "טלה", "עגל"].map(normalize);

// Words that turn a sentence back to what is wanted: "بدون سمك، بدي لحمة".
const WANT = new Set(["بدي", "بدنا", "بدك", "عبالي", "نفسي", "بس", "لكن", "want", "need", "but", "like", "רוצה", "רוצים", "בא", "אבל"]
  .map(normalize));
const isSep = (w: string) => w === "," || w === "،";

/**
 * The words being refused: "بدون سمك وجاج" → "سمك وجاج", "no red meat" → "red meat",
 * "no chicken, meat" → "chicken meat". A refusal runs to the first word that names a category
 * or an allergen (at most 3 words ahead, so "بدون سمك خفيف" still asks for something light),
 * then on through "و / or" and commas. A "want" word ("بدي", "but") ends it.
 */
function refusedWords(s: string): string {
  const t = s.match(/[\p{L}\p{N}]+|[,،]/gu) ?? [];
  const out: string[] = [];
  const wants = (w: string) => WANT.has(w) || WANT.has(w.replace(/^[وו](?=..)/, ""));
  // Takes the phrase starting at j; returns the index after it, or -1 if nothing is refused there.
  // After a comma only a named category continues the list; after the negation or "and",
  // an unknown next word ("without onions and garlic") is refused too.
  const phrase = (j: number, afterComma: boolean): number => {
    const start = j;
    while (t[j] && j - start < 3 && !isNegation(t[j]) && !AND_OR.has(t[j]) && !isSep(t[j])) {
      if (wants(t[j])) return -1;
      const named = nameEnd(t, j, CATEGORY_WORDS());
      if (named > j) {
        // "لحمه حمرا", "لحم بقر": the colour or the animal comes after the word for meat.
        const end = t[named] && (RED.includes(t[named]) || RED_MEATS.includes(t[named])) ? named + 1 : named;
        return (out.push(...t.slice(start, end)), end);
      }
      j++;
    }
    if (afterComma || !t[start] || isSep(t[start]) || wants(t[start]) || isNegation(t[start])) return -1;
    out.push(t[start]); // nothing known: refuse the next word only
    return start + 1;
  };
  for (let i = 0; i < t.length; i++) {
    if (!isNegation(t[i])) continue;
    let j = phrase(i + 1, false);
    if (j < 0) continue;
    while (t[j]) {
      let next = -1;
      if ((AND_OR.has(t[j]) || isSep(t[j])) && t[j + 1]) next = phrase(j + 1, isSep(t[j]));
      else if (/^[وו]/.test(t[j]) && t[j].length > 2 && !isNegation(t[j].slice(1))) next = phrase(j, false);
      else if (nameEnd(t, j, ALLERGEN_NAMES()) > j) {
        // A list with no "and" or comma: "no milk eggs". Only allergens continue it, so
        // "بدون سمك خفيف" still asks for something light.
        next = nameEnd(t, j, ALLERGEN_NAMES());
        out.push(...t.slice(j, next));
      }
      if (next < 0) break;
      j = next;
    }
    i = j - 1;
  }
  return out.join(" ");
}

// Words that carry no search meaning, so they are never searched for.
const STOP_WORDS = new Set([
  "بدي", "بدنا", "اشي", "شي", "شو", "في", "فيه", "من", "مع", "علي", "عن", "او", "و", "يا", "ما", "مش", "كل", "اي", "هو", "هي",
  "اليوم", "بكرا", "هلا", "لو", "سمحت", "ممكن", "عندي", "عندك", "عندكم", "انا", "احنا", "لحد", "لغايه", "حتي", "تحت", "اقل", "باقل",
  "شيكل", "شيقل", "شاقل", "شواقل", "اكل", "اكله", "وجبه", "طبق", "غدا", "عشا", "فطور", "نفسي", "جاي", "عبالي", "بالي", "زاكي", "طيب", "كويس",
  "رخيص", "كثير", "كتير", "شوي", "حساسيه", "ممنوع", "بقدر", "يكون", "تكون", "بس", "لالي", "الي", "النا", "جيب", "جيبلي", "اعطيني",
  "i", "a", "an", "the", "want", "need", "something", "anything", "some", "food", "dish", "meal", "for", "with", "to", "of", "and", "or", "me", "my",
  "we", "am", "im", "m", "is", "are", "under", "up", "less", "than", "below", "max", "nis", "ils", "shekel", "shekels", "please", "today", "lunch",
  "dinner", "free", "allergic", "allergy", "good", "cheap", "give", "have", "you", "not", "but", "very",
  "אני", "אנחנו", "רוצה", "רוצים", "משהו", "של", "עם", "עד", "פחות", "מתחת", "שקל", "שקלים", "שח", "ח", "ש", "אוכל", "מנה", "מנות", "היום", "מחר",
  "יש", "לי", "לנו", "בבקשה", "את", "זה", "או", "גם", "טעים", "זול", "אלרגי", "אלרגית", "אלרגיה", "ארוחה", "צהריים", "ערב", "לא", "כל", "בא", "תביא", "נביא",
].map(normalize));

/** Rule-based understanding of a free-text food request (ar / he / en). */
export function parseQueryRules(query: string): Intent {
  const s = normalize(query);
  const intent: Intent = { tags: [], excludeAllergens: [], keywords: [] };

  const price = parsePrice(s);
  if (price !== undefined) intent.maxPriceAgorot = price;

  const refused = refusedWords(s);
  const refusedSet = new Set(tokensOf(refused));
  const named = (text: string, tag: Tag) => TAG_WORDS[tag].some((w) => hasWord(text, w));
  const noTags = TAGS.filter((tag) => named(refused, tag));
  // "بدون لحمة" means no meat at all (chicken too, so: vegetarian). Not so for "no red meat",
  // or when chicken is asked for by name ("chicken without meat").
  const wanted = tokensOf(s).filter((w) => !refusedSet.has(w)).join(" ");
  const onlyRed = [...RED, ...RED_MEATS].some((w) => hasWord(refused, w));
  if (onlyRed && !noTags.includes("meat")) noTags.push("meat"); // "no lamb", "بدون عجل"
  const noMeatAtAll = noTags.includes("meat") && !onlyRed && !named(wanted, "chicken");
  if (noMeatAtAll) {
    if (!noTags.includes("chicken")) noTags.push("chicken");
    intent.tags.push("vegetarian");
  }
  for (const tag of TAGS) {
    // "بدون لحم" is one of the words for vegetarian: not when only red meat is refused.
    if (tag === "vegetarian" && noTags.includes("meat") && !noMeatAtAll) continue;
    if (!noTags.includes(tag) && !intent.tags.includes(tag) && named(s, tag)) intent.tags.push(tag);
  }
  if (noTags.length) intent.excludeTags = noTags;

  // An allergy statement ("حساسية", "allergic", "nut-free") keeps the loose (substring) match on
  // purpose: excluding too much is the safe side. A plain "without X" refuses only X, so
  // "fish without nuts" still asks for fish.
  if (AVOID_CUES.some((c) => s.includes(c))) {
    const allergyTalk = ALLERGY_CUES.some((c) => s.includes(c));
    const scope = allergyTalk ? s : refused;
    for (const a of ALLERGENS) {
      if (ALLERGEN_WORDS[a].some((w) => scope.includes(normalize(w)))) intent.excludeAllergens.push(a);
    }
    // "nuts" in everyday speech covers peanuts too: be conservative.
    if (intent.excludeAllergens.includes("tree_nuts") && !intent.excludeAllergens.includes("peanuts")) {
      intent.excludeAllergens.push("peanuts");
    }
    if (intent.excludeAllergens.includes("fish")) intent.tags = intent.tags.filter((t) => t !== "fish");
  }

  // What is left names a dish or an ingredient ("مقلوبة").
  const known = [...Object.values(TAG_WORDS).flat(), ...(intent.excludeAllergens.length ? Object.values(ALLERGEN_WORDS).flat() : [])];
  // Keywords keep the customer's own spelling ("مقلوبة", not the internal "مقلوبه").
  const asTyped = new Map<string, string>();
  for (const w of query.toLowerCase().split(/[^\p{L}\p{N}\p{M}]+/u)) {
    const n = normalize(w);
    if (n && !asTyped.has(n)) asTyped.set(n, w.replace(/\p{M}|ـ/gu, ""));
  }
  intent.keywords = [...new Set(tokensOf(s))].filter((w) =>
    w.length >= 2 && !/^\d+$/.test(w) && !STOP_WORDS.has(w) && !NEGATIONS.has(w) && !refusedSet.has(w) &&
    !/^ب\d/.test(w) && !known.some((k) => hasWord(w, k) || tokensOf(normalize(k)).includes(w))
  ).slice(0, 5).map((w) => asTyped.get(w) ?? w);
  return intent;
}

// The same dish in the three languages: menus are mostly in Arabic, customers also write Hebrew or English.
const SAME_DISH = [
  ["مقلوبه", "מקלובה", "maqluba", "maklouba", "makluba"],
  ["كنافه", "כנאפה", "כנפה", "knafeh", "kunafa", "knafe"],
  ["مجدره", "מג'דרה", "מגדרה", "mujaddara", "majadra"],
  ["مسخن", "מוסחן", "musakhan"],
  ["فتوش", "פטוש", "fattoush"],
  ["كبه", "קובה", "kibbeh", "kubbeh"],
  ["مفتول", "מפתול", "maftoul"],
  ["ملفوف", "כרוב", "cabbage"],
  ["محشي", "ממולא", "ממולאים", "stuffed"],
  ["فطاير", "פטאייר", "מאפה", "fatayer"],
  ["شوربه", "מרק", "soup"],
  ["عدس", "עדשים", "lentil", "lentils"],
  ["سلطه", "סלט", "salad"],
  ["رز", "ארז", "אורז", "rice"],
  ["سبانخ", "תרד", "spinach"],
  ["باذنجان", "חציל", "חצילים", "eggplant"],
  ["جبنه", "גבינה", "cheese"],
  ["حمص", "חומוס", "hummus", "chickpeas"],
  ["منسف", "מנסף", "mansaf"],
].map((g) => g.map(normalize));

/** The spellings to look for in a dish for one keyword: without prefixes, and in the other languages. */
function keywordForms(keyword: string): string[] {
  const k = normalize(keyword).trim();
  const bare = k.replace(/^(?:و?(?:ال|بال|لل)|[وبل](?=..{2})|[והבל](?=..{2}))/, "");
  const own = bare.length >= 3 && bare !== k ? [k, bare] : [k];
  const same = SAME_DISH.filter((g) => g.some((w) => own.includes(w))).flat();
  return [...new Set([...own, ...same])];
}

/** Combines the model's reading with the rules. Exclusions are always unioned (safety). */
export function mergeIntents(ai: Partial<Intent> | null, rules: Intent): Intent {
  if (!ai) return rules;
  const noTags = rules.excludeTags ?? [];
  const tags = new Set<Tag>([...(ai.tags ?? []).filter(isTag), ...rules.tags].filter((t) => !noTags.includes(t)));
  const exclude = new Set<Allergen>([...(ai.excludeAllergens ?? []).filter(isAllergen), ...rules.excludeAllergens]);
  if (exclude.has("tree_nuts")) exclude.add("peanuts");
  if (exclude.has("fish")) tags.delete("fish");
  const price = validPrice(ai.maxPriceAgorot) ?? rules.maxPriceAgorot;
  const keywords = (ai.keywords ?? []).filter((k) => typeof k === "string" && k.trim().length >= 2).slice(0, 5);
  return {
    maxPriceAgorot: price,
    tags: [...tags],
    excludeAllergens: [...exclude],
    ...(noTags.length ? { excludeTags: noTags } : {}),
    keywords,
  };
}

export const isTag = (x: unknown): x is Tag => typeof x === "string" && (TAGS as readonly string[]).includes(x);
export const isAllergen = (x: unknown): x is Allergen =>
  typeof x === "string" && (ALLERGENS as readonly string[]).includes(x);

function validPrice(v: unknown): number | undefined {
  return typeof v === "number" && v >= 500 && v <= 100000 ? Math.round(v) : undefined;
}

/**
 * The rules cannot tell a dish name from a filler word. When the request says something else
 * too (a price, a category, "without X"), words found in no dish are dropped so they don't
 * empty the list; when they are all there is ("بيتزا"), they stay and the answer is "no results".
 */
export function dropUnknownWords(intent: Intent, rows: MenuRow[]): Intent {
  const texts = rows.map((r) => normalize(`${r.name} ${r.description} ${r.ingredients}`));
  const found = intent.keywords.filter((k) => keywordForms(k).some((f) => texts.some((t) => t.includes(f))));
  const saysMore = intent.maxPriceAgorot !== undefined || intent.tags.length > 0 ||
    intent.excludeAllergens.length > 0 || (intent.excludeTags?.length ?? 0) > 0;
  return found.length || saysMore ? { ...intent, keywords: found } : intent;
}

/** Hard filters (price, allergens, sold out) then ranking with explainable reasons. */
export function rankMenu(intent: Intent, rows: MenuRow[], limit = 20): Ranked[] {
  const out: Ranked[] = [];
  const kws = intent.keywords.map((k) => ({ word: normalize(k), forms: keywordForms(k) }));
  for (const r of rows) {
    if (r.portions_left <= 0) continue;
    if (intent.maxPriceAgorot !== undefined && r.price_agorot > intent.maxPriceAgorot) continue;
    if (r.allergens.some((a) => intent.excludeAllergens.includes(a))) continue;
    if (intent.excludeTags?.some((t) => r.tags.includes(t))) continue;

    const matchedTags = r.tags.filter((t) => intent.tags.includes(t));
    const text = normalize(`${r.name} ${r.description} ${r.ingredients}`);
    const matchedKw = kws.filter((k) => k.forms.some((f) => text.includes(f))).map((k) => k.word);
    const wantsSomething = intent.tags.length > 0 || kws.length > 0;
    if (wantsSomething && matchedTags.length === 0 && matchedKw.length === 0) continue;

    const reasons: Reason[] = [];
    if (intent.maxPriceAgorot !== undefined) reasons.push({ code: "price", value: r.price_agorot });
    for (const t of matchedTags) reasons.push({ code: "tag", value: t });
    for (const k of matchedKw.slice(0, 2)) reasons.push({ code: "keyword", value: k });
    for (const a of intent.excludeAllergens) {
      if (a !== "peanuts" || !intent.excludeAllergens.includes("tree_nuts")) reasons.push({ code: "without", value: a });
    }
    const score = matchedTags.length * 10 + matchedKw.length * 15 + r.kitchen_rating - r.price_agorot / 2000;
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
