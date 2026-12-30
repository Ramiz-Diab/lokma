import { defineSecret } from "firebase-functions/params";
import { FieldValue } from "firebase-admin/firestore";
import { db, ilToday } from "./common.js";
import { isAllergen, isTag, type MenuRow } from "./rules.js";

export const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");

const USER_LIMIT = 60;

const GUEST_LIMIT = 300;

export type Body = Record<string, unknown>;

/** Atomically uses one AI call. False when today's cap is reached (guests share one bucket). */
export async function takeQuota(uid: string | undefined): Promise<boolean> {
  const ref = db.doc(`ai_usage/${uid ?? "guest"}_${ilToday()}`);
  const limit = uid ? USER_LIMIT : GUEST_LIMIT;
  return db.runTransaction(async (tx) => {
    const calls = ((await tx.get(ref)).get("calls") as number | undefined) ?? 0;
    if (calls >= limit) return false;
    tx.set(ref, { calls: calls + 1, day: ilToday(), updated_at: FieldValue.serverTimestamp() });
    return true;
  });
}

export const dayOf = (v: unknown) => typeof v === "string" && /^\d{4}-\d{2}-\d{2}$/.test(v) ? v : ilToday();

export const localeOf = (v: unknown) => ["ar", "he", "en"].includes(String(v)) ? String(v) : "ar";

/** Public dishes on offer for [day], with their kitchen's rating. */
export async function menuRows(day: string): Promise<MenuRow[]> {
  const dishes = await db.collection("dishes").where("is_public", "==", true).where("open_days", "array-contains", day).get();
  const kitchenIds = [...new Set(dishes.docs.map((d) => d.get("kitchen_id") as string))];
  const kitchens = kitchenIds.length ? await db.getAll(...kitchenIds.map((k) => db.doc(`kitchens/${k}`))) : [];
  const rating = new Map(kitchens.map((k) => [k.id, Number(k.get("rating_avg") ?? 0)]));
  return dishes.docs.map((d) => ({
    dish_id: d.id,
    kitchen_id: d.get("kitchen_id"),
    name: d.get("name"),
    description: d.get("description") ?? "",
    ingredients: d.get("ingredients") ?? "",
    price_agorot: d.get("price_agorot"),
    tags: ((d.get("tags") ?? []) as unknown[]).filter(isTag),
    allergens: ((d.get("allergens") ?? []) as unknown[]).filter(isAllergen),
    portions_left: d.get("days")?.[day]?.left ?? 0,
    kitchen_rating: rating.get(d.get("kitchen_id")) ?? 0,
  }));
}

export const LANG = { ar: "Palestinian Arabic (as spoken in Nazareth)", he: "Hebrew", en: "English" } as Record<string, string>;

// Said last, in the reply's own language: small models otherwise answer in the language of
// the facts (dish names are mostly Arabic), even when the instructions ask for Hebrew.
export const REPLY_IN = {
  ar: "اكتب الرد كله بالعربي الفلسطيني.",
  he: "כתוב את כל התשובה בעברית בלבד. שמות המנה והמטבח יכולים להישאר כמו שהם.",
  en: "Write the whole reply in English only. Dish and kitchen names may stay as written.",
} as Record<string, string>;
