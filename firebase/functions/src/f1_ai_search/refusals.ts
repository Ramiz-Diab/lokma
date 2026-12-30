import { normalize, hasWord, tokensOf } from "../f1_ai_search/text.js";
import { TAG_WORDS, ALLERGEN_WORDS, NEGATIONS, AND_OR, RED, RED_MEATS, WANT } from "../f1_ai_search/words.js";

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

const isSep = (w: string) => w === "," || w === "،";

/**
 * The words being refused: "بدون سمك وجاج" → "سمك وجاج", "no red meat" → "red meat",
 * "no chicken, meat" → "chicken meat". A refusal runs to the first word that names a category
 * or an allergen (at most 3 words ahead, so "بدون سمك خفيف" still asks for something light),
 * then on through "و / or" and commas. A "want" word ("بدي", "but") ends it.
 */
export function refusedWords(s: string): string {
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
