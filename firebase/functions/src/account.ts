// Account deletion (required by Google Play and the App Store).
// Personal data is erased; order records stay for bookkeeping, detached from the person.
// Refused while the user has orders in progress, so nobody is left waiting.

import { onCall } from "firebase-functions/v2/https";
import { FieldValue, type Query } from "firebase-admin/firestore";
import { db, auth, fail, requireAuth } from "./common.js";
import { applyKitchenStatus } from "./admin.js";
import { deletePhotos } from "./photos.js";

const OPEN = ["sent", "accepted", "ready"];

async function updateAll(q: Query, patch: (d: FirebaseFirestore.QueryDocumentSnapshot) => Record<string, unknown> | null) {
  const snap = await q.get();
  for (let i = 0; i < snap.docs.length; i += 400) {
    const batch = db.batch();
    for (const d of snap.docs.slice(i, i + 400)) {
      const p = patch(d);
      if (p === null) batch.delete(d.ref);
      else batch.update(d.ref, p);
    }
    await batch.commit();
  }
}

export async function deleteUserData(uid: string) {
  const orders = db.collection("orders");
  const [asCustomer, asCook] = await Promise.all([
    orders.where("customer_id", "==", uid).where("status", "in", OPEN).limit(1).get(),
    orders.where("kitchen_id", "==", uid).where("status", "in", OPEN).limit(1).get(),
  ]);
  if (!asCustomer.empty || !asCook.empty) fail("OPEN_ORDERS");

  // As a customer: remove name and delivery address from past orders.
  await updateAll(orders.where("customer_id", "==", uid), (d) => ({
    customer_id: null,
    customer_name: "",
    delivery_address: d.get("delivery_address") == null ? null : "—",
  }));
  // Chat messages the user wrote.
  await updateAll(db.collectionGroup("messages").where("sender_id", "==", uid), () => ({ sender_id: null, body: "—" }));
  // Reports they filed or resolved.
  await updateAll(db.collection("reports").where("reporter_id", "==", uid), () => ({ reporter_id: null }));
  await updateAll(db.collection("reports").where("resolved_by", "==", uid), () => ({ resolved_by: null }));
  await updateAll(db.collection("idempotency").where("customer_id", "==", uid), () => null);

  // As a cook: the kitchen is closed and stripped of identifying details.
  const kitchen = db.doc(`kitchens/${uid}`);
  if ((await kitchen.get()).exists) {
    await applyKitchenStatus(uid, "suspended");
    await updateAll(db.collection("dishes").where("kitchen_id", "==", uid), () => ({
      is_active: false, is_public: false, photo_path: null,
    }));
    await kitchen.collection("private").doc("info").delete();
    await kitchen.update({
      owner_id: null, name: "مطبخ محذوف", bio: "", photo_path: null, approx_lat: null, approx_lng: null,
      updated_at: FieldValue.serverTimestamp(),
    });
    // Dish and kitchen photos.
    await deletePhotos(uid).catch((e) => console.error("photo cleanup", e));
  }
  await db.doc(`profiles/${uid}`).delete();
}

export const deleteAccount = onCall(async (req) => {
  const uid = requireAuth(req);
  await deleteUserData(uid);
  await auth.deleteUser(uid);
  return { ok: true };
});
