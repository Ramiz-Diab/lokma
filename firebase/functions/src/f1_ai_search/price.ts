// Budget: a number right after "up to", or right before a currency word.
// The cue starts a word (after an optional و/ו "and"), so "كباب 12 حبة" or "thunder 50" are no budget.
const PRICE_BEFORE =
  /(?<![\p{L}\p{N}])[وו]?ب?(?:لحد|لغايه|حتي|تحت|اقل من|ب|under|less than|below|max|up to|עד|פחות מ|מתחת ל)[\s-]*₪?\s*(\d{1,4}(?:\.\d{1,2})?)(?!\d|\.\d)/u;

const PRICE_AFTER = /(?<!\d|\d\.)(\d{1,4}(?:\.\d{1,2})?)\s*(?:شيكل|شيقل|شاقل|شواقل|₪|nis|ils|shekel|ש"ח|ש״ח|שח|שקל)/;

// "₪50", "nis 50".
const PRICE_CURRENCY_FIRST = /(?:₪|(?<![\p{L}])(?:nis|ils))\s*(\d{1,4}(?:\.\d{1,2})?)(?!\d|\.\d)/u;

export function parsePrice(s: string): number | undefined {
  const m = s.match(PRICE_AFTER) ?? s.match(PRICE_CURRENCY_FIRST) ?? s.match(PRICE_BEFORE);
  const v = m ? parseFloat(m[1]) : 0; // "25.50" is 25.50 ₪, not 50
  return v >= 5 && v <= 1000 ? Math.round(v * 100) : undefined;
}
