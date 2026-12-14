// Orders: placed, moved through their statuses and expired only here.
//
//   orders/{orderId}                 the order with its items (copied name + price)
//   orders/{orderId}/events/{auto}   every status change: who, from, to, when
//   idempotency/{uid}_{key}          a retried "place order" returns the first order
//   counters/orders                  the next human-readable order number
//
// Invariants (as in the old Postgres functions):
//   1. No overselling: portions are checked and taken inside one Firestore transaction.
//   2. No duplicate orders: one order per (customer, idempotency key); every change is logged.
//   3. Privacy: the exact pickup address is given only to the customer of an accepted order.

import { onCall } from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { FieldValue, type DocumentReference } from "firebase-admin/firestore";
import {
  db, fail, requireAuth, isAdmin, id, oneOf, orderableDay, ilToday, openDays, plain,
  type DaysMap, type OrderStatus,
} from "./common.js";

const KEY_RE = /^[A-Za-z0-9-]{8,64}$/;

export const placeOrder = onCall(async (req) => {
  const uid = requireAuth(req);
  const d = (req.data ?? {}) as Record<string, unknown>;
  const kitchenId = id(d.kitchen_id);
  const day = orderableDay(d.for_day);
  const fulfilment = oneOf(d.fulfilment, ["pickup", "delivery"] as const);
  if (typeof d.idempotency_key !== "string" || !KEY_RE.test(d.idempotency_key)) fail("BAD_INPUT");
  const key = d.idempotency_key;
  const note = typeof d.note === "string" ? d.note.slice(0, 300) : "";
  const rawItems = d.items;
  if (!Array.isArray(rawItems) || rawItems.length === 0 || rawItems.length > 20) fail("BAD_ITEMS");

  // Merge duplicate dish lines; a stable order keeps the transaction's reads predictable.
  const qty = new Map<string, number>();
  for (const it of rawItems as Record<string, unknown>[]) {
    const dishId = id(it?.dish_id);
    const q = it?.qty;
    if (typeof q !== "number" || !Number.isInteger(q)) fail("BAD_QTY");
    qty.set(dishId, (qty.get(dishId) ?? 0) + q);
  }
  for (const q of qty.values()) if (q < 1 || q > 50) fail("BAD_QTY");
  const dishIds = [...qty.keys()].sort();

  const idemRef = db.doc(`idempotency/${uid}_${key}`);
  const orderId = await db.runTransaction(async (tx) => {
    // Idempotency: a retried request returns the original order.
    const idem = await tx.get(idemRef);
    if (idem.exists) return idem.get("order_id") as string;

    const kitchen = await tx.get(db.doc(`kitchens/${kitchenId}`));
    if (!kitchen.exists || kitchen.get("status") !== "approved") fail("KITCHEN_UNAVAILABLE");
    if (kitchen.get("owner_id") === uid) fail("OWN_KITCHEN");

    let fee = 0;
    let address: string | null = null;
    if (fulfilment === "delivery") {
      if (kitchen.get("delivers") !== true) fail("NO_DELIVERY");
      address = typeof d.delivery_address === "string" ? d.delivery_address.trim() : "";
      if (!address) fail("ADDRESS_REQUIRED");
      if (address.length > 300) fail("BAD_INPUT");
      fee = kitchen.get("delivery_fee_agorot") ?? 0;
    }

    const profile = await tx.get(db.doc(`profiles/${uid}`));
    const counterRef = db.doc("counters/orders");
    const counter = await tx.get(counterRef);
    const dishRefs = dishIds.map((x) => db.doc(`dishes/${x}`));
    const dishes = await tx.getAll(...dishRefs);

    const items: { dish_id: string; dish_name: string; qty: number; unit_price_agorot: number }[] = [];
    const updates: [DocumentReference, DaysMap][] = [];
    let subtotal = 0;
    dishes.forEach((dish, i) => {
      const dishId = dishIds[i];
      const want = qty.get(dishId)!;
      if (!dish.exists || dish.get("kitchen_id") !== kitchenId || dish.get("is_active") !== true ||
        dish.get("allergens_confirmed_at") == null) {
        fail("DISH_UNAVAILABLE", dishId);
      }
      const days: DaysMap = { ...(dish.get("days") ?? {}) };
      const left = days[day]?.left ?? 0;
      if (!days[day] || left < want) fail("SOLD_OUT", dishId, left);
      days[day] = { total: days[day].total, left: left - want };
      updates.push([dishRefs[i], days]);
      const price = dish.get("price_agorot") as number;
      items.push({ dish_id: dishId, dish_name: dish.get("name"), qty: want, unit_price_agorot: price });
      subtotal += want * price;
    });

    const number = ((counter.get("next") as number | undefined) ?? 1);
    const orderRef = db.collection("orders").doc();
    const now = FieldValue.serverTimestamp();
    for (const [ref, days] of updates) tx.update(ref, { days, open_days: openDays(days) });
    tx.set(counterRef, { next: number + 1 }, { merge: true });
    tx.set(orderRef, {
      number,
      customer_id: uid,
      customer_name: (profile.get("full_name") as string | undefined) ?? "",
      kitchen_id: kitchenId,
      kitchen_name: kitchen.get("name"),
      for_day: day,
      fulfilment,
      delivery_address: address,
      note,
      status: "sent",
      cancelled_from: null,
      subtotal_agorot: subtotal,
      delivery_fee_agorot: fee,
      total_agorot: subtotal + fee,
      items,
      created_at: now,
      updated_at: now,
    });
    tx.set(orderRef.collection("events").doc(), { actor_id: uid, from_status: null, to_status: "sent", created_at: now });
    tx.set(idemRef, { order_id: orderRef.id, customer_id: uid, created_at: now });
    return orderRef.id;
  });
  return plain(await db.doc(`orders/${orderId}`).get());
});

const COOK_MOVES: [OrderStatus, OrderStatus][] = [
  ["sent", "accepted"],
  ["sent", "rejected"],
  ["accepted", "ready"],
  ["accepted", "cancelled"],
  ["ready", "picked_up"],
  ["ready", "cancelled"],
];

/**
 * Who may move an order where. Rejected/cancelled before the food is ready gives
 * the portions back to the menu. Every change is logged.
 */
export const setOrderStatus = onCall(async (req) => {
  const uid = requireAuth(req);
  const ref = db.doc(`orders/${id(req.data?.order_id)}`);
  const to = oneOf(req.data?.to, [
    "sent", "accepted", "rejected", "ready", "picked_up", "cancelled",
  ] as const, "BAD_TRANSITION");

  await db.runTransaction(async (tx) => {
    const order = await tx.get(ref);
    if (!order.exists) fail("NOT_FOUND");
    const kitchen = await tx.get(db.doc(`kitchens/${order.get("kitchen_id")}`));
    const from = order.get("status") as OrderStatus;

    let allowed: boolean;
    if (kitchen.get("owner_id") === uid) {
      allowed = COOK_MOVES.some(([a, b]) => a === from && b === to);
    } else if (order.get("customer_id") === uid) {
      allowed = from === "sent" && to === "cancelled";
    } else if (await isAdmin(uid, tx)) {
      allowed = to === "cancelled" && ["sent", "accepted", "ready"].includes(from);
    } else {
      fail("FORBIDDEN");
    }
    if (!allowed) fail("BAD_TRANSITION", `${from}->${to}`);

    // Food not cooked yet: give the portions back to the menu.
    const restore = (to === "rejected" || to === "cancelled") && (from === "sent" || from === "accepted");
    const items = (order.get("items") ?? []) as { dish_id: string; qty: number }[];
    const dishRefs = restore ? items.map((i) => db.doc(`dishes/${i.dish_id}`)) : [];
    const dishes = dishRefs.length ? await tx.getAll(...dishRefs) : [];
    const day = order.get("for_day") as string;
    dishes.forEach((dish, i) => {
      if (!dish.exists) return;
      const days: DaysMap = { ...(dish.get("days") ?? {}) };
      if (!days[day]) return;
      days[day] = { total: days[day].total, left: Math.min(days[day].total, days[day].left + items[i].qty) };
      tx.update(dishRefs[i], { days, open_days: openDays(days) });
    });

    const now = FieldValue.serverTimestamp();
    tx.update(ref, {
      status: to,
      ...(to === "cancelled" ? { cancelled_from: from } : {}),
      updated_at: now,
    });
    tx.set(ref.collection("events").doc(), { actor_id: uid, from_status: from, to_status: to, created_at: now });
  });
  return plain(await ref.get());
});

/** Exact pickup address: only for the customer of an accepted/ready order, and the cook. */
export const getPickupAddress = onCall(async (req) => {
  const uid = requireAuth(req);
  const order = await db.doc(`orders/${id(req.data?.order_id)}`).get();
  if (!order.exists) return { address: null };
  const kitchenId = order.get("kitchen_id") as string;
  const kitchen = await db.doc(`kitchens/${kitchenId}`).get();
  const ok = (order.get("customer_id") === uid && ["accepted", "ready"].includes(order.get("status"))) ||
    kitchen.get("owner_id") === uid;
  if (!ok) return { address: null };
  const priv = await db.doc(`kitchens/${kitchenId}/private/info`).get();
  return { address: (priv.get("address") as string | undefined) ?? null };
});

/** An order still 'sent' after its day has passed is cancelled and logged. Runs every 15 minutes. */
export async function expireStale(today = ilToday()): Promise<number> {
  const stale = await db.collection("orders").where("status", "==", "sent").where("for_day", "<", today).get();
  let n = 0;
  for (const doc of stale.docs) {
    await db.runTransaction(async (tx) => {
      const o = await tx.get(doc.ref);
      if (o.get("status") !== "sent") return;
      const now = FieldValue.serverTimestamp();
      tx.update(doc.ref, { status: "cancelled", cancelled_from: "sent", updated_at: now });
      tx.set(doc.ref.collection("events").doc(), { actor_id: null, from_status: "sent", to_status: "cancelled", created_at: now });
      n++;
    });
  }
  return n;
}

export const expireStaleOrders = onSchedule({ schedule: "every 15 minutes", timeZone: "Asia/Jerusalem" }, async () => {
  const n = await expireStale();
  if (n) console.log(`expired ${n} stale orders`);
});

