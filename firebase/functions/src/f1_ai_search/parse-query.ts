import { TAGS, type Tag, ALLERGENS, type Intent } from "../f1_ai_search/types.js";
import { normalize, hasWord, tokensOf } from "../f1_ai_search/text.js";
import { TAG_WORDS, ALLERGEN_WORDS, ALLERGY_CUES, AVOID_CUES, NEGATIONS, DONT_WANT, RED, RED_MEATS, STOP_WORDS } from "../f1_ai_search/words.js";
import { parsePrice } from "../f1_ai_search/price.js";
import { refusedWords } from "../f1_ai_search/refusals.js";

/** Rule-based understanding of a free-text food request (ar / he / en). */
export function parseQueryRules(query: string): Intent {
  const s = normalize(query).replace(DONT_WANT, " بدون ");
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
