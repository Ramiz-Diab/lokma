import { type Tag, type Allergen, type Intent, type MenuRow, type Reason, type Ranked, isTag, isAllergen } from "../f1_ai_search/types.js";
import { normalize } from "../f1_ai_search/text.js";
import { SAME_DISH } from "../f1_ai_search/words.js";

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
