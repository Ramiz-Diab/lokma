// Reviews (after pickup) and problem reports (by either party of an order).
//
//   reviews/{orderId}   public: stars, comment, kitchen, date. Who wrote it is NOT stored here.
//   reports/{auto}      the reporter and admins only.
//
// Chat messages (orders/{orderId}/messages) are written straight from the app;
// firestore.rules checks the sender is a party of the order.

import { onCall } from "firebase-functions/v2/https";
import { AggregateField, FieldValue } from "firebase-admin/firestore";
import { db, fail, requireAuth, str, int, id, oneOf, plain, REPORT_REASONS } from "./common.js";

export const submitReview = onCall(async (req) => {
  const uid = requireAuth(req);
  const orderId = id(req.data?.order_id);
  const stars = int(req.data?.stars, 1, 5);
  const comment = typeof req.data?.comment === "string" ? req.data.comment.trim().slice(0, 500) : "";

  const order = await db.doc(`orders/${orderId}`).get();
  if (!order.exists || order.get("customer_id") !== uid) fail("FORBIDDEN");
  if (order.get("status") !== "picked_up") fail("NOT_PICKED_UP");
  const kitchenId = order.get("kitchen_id") as string;

  const ref = db.doc(`reviews/${orderId}`);
  await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    tx.set(ref, {
      kitchen_id: kitchenId,
      stars,
      comment,
      created_at: cur.exists ? cur.get("created_at") : FieldValue.serverTimestamp(),
    });
  });

  // Recompute the kitchen's rating from all its reviews.
  const agg = await db.collection("reviews").where("kitchen_id", "==", kitchenId)
    .aggregate({ avg: AggregateField.average("stars"), cnt: AggregateField.count() }).get();
  const { avg, cnt } = agg.data();
  await db.doc(`kitchens/${kitchenId}`).update({
    rating_avg: Math.round((avg ?? 0) * 100) / 100,
    rating_count: cnt,
  });
  return plain(await ref.get(), "order_id");
});

/** Report a problem with one of your own orders. The kitchen is taken from the order. */
export const submitReport = onCall(async (req) => {
  const uid = requireAuth(req);
  const orderId = id(req.data?.order_id);
  const reason = oneOf(req.data?.reason, REPORT_REASONS);
  const body = str(typeof req.data?.body === "string" ? req.data.body.slice(0, 1000) : "", { max: 1000 });

  const order = await db.doc(`orders/${orderId}`).get();
  if (!order.exists) fail("FORBIDDEN");
  const kitchen = await db.doc(`kitchens/${order.get("kitchen_id")}`).get();
  if (order.get("customer_id") !== uid && kitchen.get("owner_id") !== uid) fail("FORBIDDEN");

  const ref = db.collection("reports").doc();
  await ref.set({
    reporter_id: uid,
    order_id: orderId,
    order_number: order.get("number"),
    kitchen_id: order.get("kitchen_id"),
    kitchen_name: kitchen.get("name") ?? order.get("kitchen_name") ?? null,
    reason,
    body,
    status: "open",
    admin_note: "",
    created_at: FieldValue.serverTimestamp(),
    resolved_at: null,
    resolved_by: null,
  });
  return plain(await ref.get());
});
