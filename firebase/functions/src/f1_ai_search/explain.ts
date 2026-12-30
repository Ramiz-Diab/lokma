import { db, fail, isAdmin } from "../common.js";
import { geminiText } from "../gemini.js";
import { type Body, takeQuota, localeOf, LANG, REPLY_IN } from "../ai-shared.js";

// ---------------------------------------------------------------- explain (customer)
export async function explain(uid: string | undefined, body: Body) {
  const dishId = String(body.dish_id ?? "");
  const locale = localeOf(body.locale);
  if (!/^[A-Za-z0-9_-]{1,128}$/.test(dishId)) fail("DISH_UNAVAILABLE");
  const d = await db.doc(`dishes/${dishId}`).get();
  // Same visibility as reading the dish: public, the cook's own, or an admin.
  if (!d.exists || !(d.get("is_public") === true || d.get("kitchen_id") === uid || await isAdmin(uid))) {
    fail("DISH_UNAVAILABLE");
  }
  const kitchen = await db.doc(`kitchens/${d.get("kitchen_id")}`).get();
  const facts = [
    `Dish: ${d.get("name")}`,
    `Kitchen: ${kitchen.get("name") ?? ""} (${kitchen.get("town") ?? ""})`,
    `Cook's description: ${d.get("description") || "(none)"}`,
    `Ingredients (from the cook): ${d.get("ingredients") || "(not listed)"}`,
    `Tags: ${(d.get("tags") ?? []).join(", ") || "(none)"}`,
    `Allergens confirmed by the cook: ${(d.get("allergens") ?? []).join(", ") || "(none — the cook declared no allergens; say this in the reply's language, never in English)"}`,
  ].join("\n");
  let text: string | null = null;
  if (await takeQuota(uid)) {
    text = await geminiText(
      `Explain a home-cooked dish to a customer in ${LANG[locale]}, in 3-5 short friendly sentences: what it is, what's in it, and who it suits (e.g. light lunch, hearty meal).
Use ONLY the facts given. Do not add ingredients. About allergens, state only the confirmed list exactly as given and add that people with severe allergies should message the kitchen first. Never say a dish is allergen-free or safe for allergies.
Write the WHOLE reply in ${LANG[locale]} only, even when the facts below are in another language: translate them, and keep only the dish and kitchen names as written. Speak to the customer without assuming their gender.`,
      `${facts}\n\n${REPLY_IN[locale]}`,
    );
  }
  return { ai: text !== null, text: text ?? null };
}
