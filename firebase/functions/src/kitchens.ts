// The cook's own kitchen and dishes.
//
// Data layout:
//   kitchens/{ownerUid}                one kitchen per cook; the doc id IS the owner's uid
//   kitchens/{ownerUid}/private/info   exact address + pickup notes (owner and admin only)
//   dishes/{dishId}                    the dish, its daily portions (`days` map) and
//                                      `is_public` (active + allergens confirmed + kitchen approved)

import { onCall } from "firebase-functions/v2/https";
import { FieldValue } from "firebase-admin/firestore";
import {
  db, fail, requireAuth, str, int, id, oneOf, orderableDay, ilToday, openDays, isPublicDish, pruneDays,
  type DaysMap,
} from "./common.js";
import { ALLERGENS, TAGS } from "./rules.js";

/** Throws unless [uid] owns kitchen [kitchenId]. */
async function requireOwnKitchen(uid: string, kitchenId: string) {
  const k = await db.doc(`kitchens/${kitchenId}`).get();
  if (!k.exists || k.get("owner_id") !== uid) fail("FORBIDDEN");
  return k;
}

/** Create or update the caller's kitchen (status and rating are never set here). */
export const saveKitchen = onCall(async (req) => {
  const uid = requireAuth(req);
  const d = (req.data ?? {}) as Record<string, unknown>;
  const delivers = d.delivers === true;
  const fields = {
    name: str(d.name, { min: 2, max: 60 }),
    bio: str(d.bio, { max: 500 }),
    town: str(d.town, { min: 2, max: 60 }),
    delivers,
    delivery_fee_agorot: delivers ? int(d.delivery_fee_agorot ?? 0, 0, 10000) : 0,
  };
  const priv = {
    address: str(d.address, { min: 3, max: 300 }),
    pickup_notes: str(d.pickup_notes, { max: 300 }),
  };
  const ref = db.doc(`kitchens/${uid}`);
  await db.runTransaction(async (tx) => {
    const k = await tx.get(ref);
    if (k.exists) {
      if (k.get("owner_id") !== uid) fail("FORBIDDEN");
      tx.update(ref, { ...fields, updated_at: FieldValue.serverTimestamp() });
    } else {
      tx.set(ref, {
        ...fields,
        owner_id: uid,
        status: "pending",
        rating_avg: 0,
        rating_count: 0,
        photo_path: null,
        approx_lat: null,
        approx_lng: null,
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
      });
    }
    tx.set(ref.collection("private").doc("info"), priv);
  });
  return { id: uid };
});

function dishFields(kitchenId: string, d: Record<string, unknown>) {
  const tags = Array.isArray(d.tags) ? d.tags : [];
  const allergens = Array.isArray(d.allergens) ? d.allergens : [];
  const photo = d.photo_path ?? null;
  if (photo !== null && (typeof photo !== "string" || !photo.startsWith(`${kitchenId}/`) || photo.length > 200)) {
    fail("BAD_INPUT");
  }
  return {
    name: str(d.name, { min: 2, max: 80 }),
    description: str(d.description, { max: 1000 }),
    ingredients: str(d.ingredients, { max: 500 }),
    price_agorot: int(d.price_agorot, 100, 100000),
    tags: [...new Set(tags.map((t) => oneOf(t, TAGS)))],
    allergens: [...new Set(allergens.map((a) => oneOf(a, ALLERGENS)))],
    photo_path: photo as string | null,
    is_active: d.is_active !== false,
  };
}

/**
 * Create (no dish_id) or update a dish. Allergen rule: the server stamps the
 * confirmation time; a dish saved without the cook's confirmation is hidden.
 */
export const saveDish = onCall(async (req) => {
  const uid = requireAuth(req);
  const d = (req.data ?? {}) as Record<string, unknown>;
  const kitchenId = uid;
  const kitchen = await requireOwnKitchen(uid, kitchenId);
  const fields = dishFields(kitchenId, d);
  const confirmedAt = d.allergens_confirmed === true ? FieldValue.serverTimestamp() : null;
  const kitchenApproved = kitchen.get("status") === "approved";

  if (d.dish_id === undefined || d.dish_id === null) {
    const ref = db.collection("dishes").doc();
    await ref.set({
      ...fields,
      kitchen_id: kitchenId,
      allergens_confirmed_at: confirmedAt,
      kitchen_approved: kitchenApproved,
      is_public: isPublicDish({ ...fields, allergens_confirmed_at: confirmedAt, kitchen_approved: kitchenApproved }),
      days: {},
      open_days: [],
      created_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp(),
    });
    return { id: ref.id };
  }

  const ref = db.doc(`dishes/${id(d.dish_id)}`);
  await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    if (!cur.exists || cur.get("kitchen_id") !== kitchenId) fail("FORBIDDEN");
    tx.update(ref, {
      ...fields,
      allergens_confirmed_at: confirmedAt,
      kitchen_approved: kitchenApproved,
      is_public: isPublicDish({ ...fields, allergens_confirmed_at: confirmedAt, kitchen_approved: kitchenApproved }),
      updated_at: FieldValue.serverTimestamp(),
    });
  });
  return { id: ref.id };
});

export const setDishActive = onCall(async (req) => {
  const uid = requireAuth(req);
  const ref = db.doc(`dishes/${id(req.data?.dish_id)}`);
  const active = req.data?.active === true;
  await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    if (!cur.exists || cur.get("kitchen_id") !== uid) fail("FORBIDDEN");
    const next = { ...cur.data(), is_active: active };
    tx.update(ref, { is_active: active, is_public: isPublicDish(next), updated_at: FieldValue.serverTimestamp() });
  });
  return { ok: true };
});

/**
 * Deletes a dish nobody ever ordered. One that was ordered is only hidden, so open and
 * past orders stay whole. Returns which of the two happened.
 */
export const deleteDish = onCall(async (req) => {
  const uid = requireAuth(req);
  const ref = db.doc(`dishes/${id(req.data?.dish_id)}`);
  // Placing an order updates the dish too, so an order arriving meanwhile restarts this.
  const hidden = await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    if (!cur.exists || cur.get("kitchen_id") !== uid) fail("FORBIDDEN");
    const orders = await tx.get(db.collection("orders").where("kitchen_id", "==", uid).select("items"));
    const ordered = orders.docs.some((o) =>
      ((o.get("items") ?? []) as { dish_id: string }[]).some((i) => i.dish_id === ref.id));
    if (ordered) tx.update(ref, { is_active: false, is_public: false, updated_at: FieldValue.serverTimestamp() });
    else tx.delete(ref);
    return ordered;
  });
  return { ok: true, hidden };
});

/**
 * Cook sets how many portions they will cook for a day (today .. +7 days).
 * Portions already sold are kept: the new total cannot go below them.
 */
export const setDishDay = onCall(async (req) => {
  const uid = requireAuth(req);
  const ref = db.doc(`dishes/${id(req.data?.dish_id)}`);
  const day = orderableDay(req.data?.day);
  const total = int(req.data?.portions_total, 0, 500, "BAD_PORTIONS");
  return db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    if (!cur.exists) fail("FORBIDDEN");
    const kitchen = await tx.get(db.doc(`kitchens/${cur.get("kitchen_id")}`));
    if (!kitchen.exists || kitchen.get("owner_id") !== uid) fail("FORBIDDEN");

    const days: DaysMap = { ...(cur.get("days") ?? {}) };
    const old = days[day];
    const sold = old ? old.total - old.left : 0;
    if (total < sold) fail("BELOW_SOLD", sold);
    days[day] = { total, left: total - sold };
    const kept = pruneDays(days, ilToday());
    tx.update(ref, { days: kept, open_days: openDays(kept) });
    return { dish_id: ref.id, day, portions_total: total, portions_left: total - sold };
  });
});
