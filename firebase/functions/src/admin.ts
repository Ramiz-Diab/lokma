// Admin tooling: kitchen moderation, problem reports, dashboard numbers, monthly statements.
// An admin is a user whose profiles/{uid}.is_admin is true (set only with the Admin SDK:
// see scripts/make-admin.mjs). Admins read reports straight from Firestore (rules allow it).

import { onCall } from "firebase-functions/v2/https";
import { FieldValue } from "firebase-admin/firestore";
import { db, fail, requireAdmin, id, oneOf, ilToday, dayArg, plain, isPublicDish, KITCHEN_STATUSES } from "./common.js";

/** Approve, suspend or return a kitchen to pending; its dishes follow on the public menu. */
export async function applyKitchenStatus(kitchenId: string, status: string) {
  await db.doc(`kitchens/${kitchenId}`).update({ status, updated_at: FieldValue.serverTimestamp() });
  const approved = status === "approved";
  const dishes = await db.collection("dishes").where("kitchen_id", "==", kitchenId).get();
  for (let i = 0; i < dishes.docs.length; i += 400) {
    const batch = db.batch();
    for (const d of dishes.docs.slice(i, i + 400)) {
      batch.update(d.ref, {
        kitchen_approved: approved,
        is_public: isPublicDish({ ...d.data(), kitchen_approved: approved }),
      });
    }
    await batch.commit();
  }
}

export const adminSetKitchenStatus = onCall(async (req) => {
  await requireAdmin(req);
  const kitchenId = id(req.data?.kitchen_id);
  const status = oneOf(req.data?.status, KITCHEN_STATUSES);
  const k = await db.doc(`kitchens/${kitchenId}`).get();
  if (!k.exists) fail("NOT_FOUND");
  await applyKitchenStatus(kitchenId, status);
  return plain(await db.doc(`kitchens/${kitchenId}`).get());
});

/** Every kitchen with its private address (for vetting) and how many dishes it has. */
export const adminKitchens = onCall(async (req) => {
  await requireAdmin(req);
  const kitchens = await db.collection("kitchens").orderBy("created_at", "desc").get();
  return Promise.all(kitchens.docs.map(async (k) => {
    const [priv, count] = await Promise.all([
      k.ref.collection("private").doc("info").get(),
      db.collection("dishes").where("kitchen_id", "==", k.id).count().get(),
    ]);
    return { kitchen: plain(k), address: (priv.get("address") as string | undefined) ?? null, dish_count: count.data().count };
  }));
});

export const adminResolveReport = onCall(async (req) => {
  const uid = await requireAdmin(req);
  const ref = db.doc(`reports/${id(req.data?.report_id)}`);
  const note = typeof req.data?.note === "string" ? req.data.note.trim().slice(0, 1000) : "";
  if (!(await ref.get()).exists) fail("NOT_FOUND");
  await ref.update({ status: "resolved", admin_note: note, resolved_at: FieldValue.serverTimestamp(), resolved_by: uid });
  return plain(await ref.get());
});

/** Dashboard numbers for the admin home. */
export const adminOverview = onCall(async (req) => {
  await requireAdmin(req);
  const count = async (q: FirebaseFirestore.Query) => (await q.count().get()).data().count;
  const kitchens = db.collection("kitchens");
  const orders = db.collection("orders");
  const [pending, approved, today, open, reports, customerIds] = await Promise.all([
    count(kitchens.where("status", "==", "pending")),
    count(kitchens.where("status", "==", "approved")),
    count(orders.where("for_day", "==", ilToday()).where("status", "in", ["sent", "accepted", "ready", "picked_up"])),
    count(orders.where("status", "in", ["sent", "accepted", "ready"])),
    count(db.collection("reports").where("status", "==", "open")),
    orders.select("customer_id").get(),
  ]);
  const customers = new Set(customerIds.docs.map((d) => d.get("customer_id")).filter(Boolean)).size;
  return {
    pending_kitchens: pending,
    approved_kitchens: approved,
    orders_today: today,
    open_orders: open,
    open_reports: reports,
    customers,
  };
});

/**
 * Monthly statement per kitchen. The fee is computed at the rate passed in (basis points),
 * on food only (not the cook's delivery fee), so the beta can run at 0%.
 */
export const adminMonthlyStatement = onCall(async (req) => {
  await requireAdmin(req);
  const month = dayArg(req.data?.month, "BAD_INPUT").slice(0, 7);
  const feeBps = req.data?.fee_bps ?? 0;
  if (typeof feeBps !== "number" || !Number.isInteger(feeBps) || feeBps < 0 || feeBps > 3000) fail("BAD_INPUT");
  const from = `${month}-01`;
  const next = new Date(`${from}T00:00:00Z`);
  next.setUTCMonth(next.getUTCMonth() + 1);
  const to = next.toISOString().slice(0, 10);

  const orders = await db.collection("orders").where("for_day", ">=", from).where("for_day", "<", to).get();
  const rows = new Map<string, {
    kitchen_id: string; kitchen_name: string; town: string; completed_orders: number; gross_agorot: number;
    fee_agorot: number; declined: number; cancelled: number; no_shows: number;
  }>();
  for (const o of orders.docs) {
    const k = o.get("kitchen_id") as string;
    if (!rows.has(k)) {
      rows.set(k, {
        kitchen_id: k, kitchen_name: o.get("kitchen_name") ?? "", town: "", completed_orders: 0,
        gross_agorot: 0, fee_agorot: 0, declined: 0, cancelled: 0, no_shows: 0,
      });
    }
    const r = rows.get(k)!;
    const status = o.get("status");
    if (status === "picked_up") {
      r.completed_orders++;
      r.gross_agorot += o.get("subtotal_agorot") as number;
    } else if (status === "rejected") {
      r.declined++;
    } else if (status === "cancelled") {
      r.cancelled++;
      if (o.get("cancelled_from") === "ready") r.no_shows++;
    }
  }
  const kitchens = rows.size ? await db.getAll(...[...rows.keys()].map((k) => db.doc(`kitchens/${k}`))) : [];
  for (const k of kitchens) {
    const r = rows.get(k.id)!;
    if (k.exists) {
      r.kitchen_name = k.get("name");
      r.town = k.get("town");
    }
  }
  return [...rows.values()]
    .map((r) => ({ ...r, fee_agorot: Math.round(r.gross_agorot * feeBps / 10000) }))
    .sort((a, b) => b.gross_agorot - a.gross_agorot);
});
