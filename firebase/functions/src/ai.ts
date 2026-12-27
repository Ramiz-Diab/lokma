// Lokma AI endpoint. One callable, several actions:
//   search     – free-text food request → filtered, ranked dishes with reasons
//   recommend  – "for you" list from past orders (no model call)
//   draft      – cook: description, tags, allergen suggestions, price range for a new dish
//   explain    – customer: plain-language explanation of a dish, grounded in its data
//   forecast   – cook: portions to prepare per dish, from sales history
// Every action works without Gemini (rules fallback). The response says `ai: true|false`.
// The Gemini key lives only here (secret GEMINI_API_KEY). Daily caps keep costs bounded.

import { onCall, type CallableRequest } from "firebase-functions/v2/https";
import { fail } from "./common.js";
import { GEMINI_API_KEY, type Body } from "./ai-shared.js";
import { search, recommendFor } from "./f1_ai_search/search.js";
import { draft } from "./f4_dish_editor/draft.js";
import { explain } from "./f1_ai_search/explain.js";
import { forecastFor } from "./f6_forecast/forecast.js";

// ---------------------------------------------------------------- entry
export const ai = onCall({ secrets: [GEMINI_API_KEY], timeoutSeconds: 30 }, async (req: CallableRequest) => {
  const body = (req.data ?? {}) as Body;
  const uid = req.auth?.uid;
  switch (body.action) {
    case "search": return search(uid, body);
    case "recommend": return recommendFor(uid, body);
    case "draft": return draft(uid, body);
    case "explain": return explain(uid, body);
    case "forecast": return forecastFor(uid, body);
    default: fail("BAD_INPUT");
  }
});
