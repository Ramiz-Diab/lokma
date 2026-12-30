import { type Tag, ALLERGENS, type Allergen } from "../f1_ai_search/types.js";
import { normalize } from "../f1_ai_search/text.js";
import { INGREDIENT_ALLERGENS } from "../f1_ai_search/words.js";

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
