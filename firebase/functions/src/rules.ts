// Deterministic logic shared by the AI function. It is used:
//  1) as the fallback when Gemini is unavailable (no key, timeout, quota), and
//  2) as a safety net on top of Gemini (allergen exclusions are always unioned in,
//     prices clamped, enums validated). Safety never depends on the model.
export { TAGS, ALLERGENS, isTag, isAllergen } from "./f1_ai_search/types.js";
export type { Tag, Allergen, Intent, MenuRow, Reason, Ranked } from "./f1_ai_search/types.js";
export { normalize } from "./f1_ai_search/text.js";
export { parseQueryRules } from "./f1_ai_search/parse-query.js";
export { mergeIntents, dropUnknownWords, rankMenu, recommend } from "./f1_ai_search/rank.js";
export { suggestAllergens, draftRules, clampRange } from "./f4_dish_editor/draft-rules.js";
export type { DraftOut } from "./f4_dish_editor/draft-rules.js";
export { forecast, cleanTip } from "./f6_forecast/forecast-rules.js";
export type { StatRow, ForecastRow } from "./f6_forecast/forecast-rules.js";
