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

const escapeRe = (w: string) => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

// Attached prefixes (Arabic "وال/بال/لل", Hebrew ו/ה/ב/ל/כ/מ) and common endings.
// No Hebrew ש prefix: it would read "שקל" (shekel) as "קל" (light).
const PREFIX = "(?:[وف]?(?:ال|بال|لل|[بلك])?|[והבלכמ]{0,2})";

const SUFFIX = "(?:ه|ات|ين|يه|ים|ות|ה|ית|s|y)?";

/** True when [word] appears in [s] as a whole word, not inside another one. */
export function hasWord(s: string, word: string): boolean {
  return new RegExp(`(?<![\\p{L}\\p{N}])${PREFIX}${escapeRe(normalize(word))}${SUFFIX}(?![\\p{L}\\p{N}])`, "u").test(s);
}

export const tokensOf = (s: string) => s.split(/[^\p{L}\p{N}]+/u).filter(Boolean);
