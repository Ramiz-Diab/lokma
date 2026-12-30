// End-to-end checks of the Cloud Functions on the local emulators:
// sign-in by email code, kitchens and dishes, no overselling, idempotent orders,
// status rules, pickup-address privacy, reviews, reports, admin, AI fallback, account deletion.
import { test, before } from "node:test";
import assert from "node:assert/strict";
import { call, ok, login, db, ilDay, key, clearFirestore } from "./helpers.mjs";
import { existsSync, readFileSync } from "node:fs";

// The emulator gives the functions the key in .secret.local, if there is one. Without it every
// AI answer comes from the rules (ai: false); with it, it may come from Gemini (ai: true).
const SECRETS = new URL("../.secret.local", import.meta.url);
const HAS_GEMINI = existsSync(SECRETS) && /^GEMINI_API_KEY=\S+/m.test(readFileSync(SECRETS, "utf8"));

let cook, shopper, shopper2, admin, dishId;
let shopper2Ordered = false; // decided by the race for the last portions
const today = ilDay(0);

before(async () => {
  await clearFirestore();
  cook = await login("cook@lokma.test", "101101");
  shopper = await login("shopper@lokma.test", "222222");
  shopper2 = await login("shopper2@lokma.test", "333333");
  admin = await login("admin@lokma.test", "999999");
  await db.doc(`profiles/${admin.uid}`).update({ is_admin: true });
});

test("email code: wrong code counts down, then locks; no phone sign-in exists", async () => {
  const email = `t${Date.now()}@lokma.test`;
  await ok("sendLoginCode", { email });
  assert.equal((await call("sendLoginCode", { email })).error, "LOKMA_TOO_SOON");
  assert.equal((await call("verifyLoginCode", { email, code: "000000" })).error, "LOKMA_CODE_WRONG:4");
  for (let i = 0; i < 4; i++) await call("verifyLoginCode", { email, code: "000001" });
  assert.equal((await call("verifyLoginCode", { email, code: "000002" })).error, "LOKMA_CODE_LOCKED");
  assert.equal((await call("sendLoginCode", { email: "not-an-email" })).error, "LOKMA_BAD_EMAIL");
  assert.equal((await call("sendLoginCode", { phone: "+972500000001" })).error, "LOKMA_BAD_EMAIL");
});

test("kitchen starts pending; dishes are hidden until approved and allergens confirmed", async () => {
  await ok("saveKitchen", {
    name: "مطبخ تجربة", bio: "", town: "الناصرة", delivers: true, delivery_fee_agorot: 1000,
    address: "شارع 1، الناصرة", pickup_notes: "",
  }, cook.token);
  const k = await db.doc(`kitchens/${cook.uid}`).get();
  assert.equal(k.get("status"), "pending");
  assert.equal(k.get("owner_id"), cook.uid);

  const d = await ok("saveDish", {
    name: "مقلوبة", description: "", ingredients: "رز، دجاج", price_agorot: 4500,
    tags: ["chicken"], allergens: [], allergens_confirmed: false,
  }, cook.token);
  dishId = d.id;
  assert.equal((await db.doc(`dishes/${dishId}`).get()).get("is_public"), false);

  assert.equal((await call("adminSetKitchenStatus", { kitchen_id: cook.uid, status: "approved" }, shopper.token)).error,
    "LOKMA_FORBIDDEN");
  await ok("adminSetKitchenStatus", { kitchen_id: cook.uid, status: "approved" }, admin.token);
  assert.equal((await db.doc(`dishes/${dishId}`).get()).get("is_public"), false, "still unconfirmed");

  await ok("saveDish", {
    dish_id: dishId, name: "مقلوبة", description: "", ingredients: "رز، دجاج", price_agorot: 4500,
    tags: ["chicken"], allergens: [], allergens_confirmed: true,
  }, cook.token);
  const dish = await db.doc(`dishes/${dishId}`).get();
  assert.equal(dish.get("is_public"), true);
  assert.ok(dish.get("allergens_confirmed_at"));

  assert.equal((await call("saveDish", {
    dish_id: dishId, name: "x2", price_agorot: 4500, allergens_confirmed: true,
  }, shopper.token)).error, "LOKMA_FORBIDDEN");
});

test("portions: only today..+7, never below what is sold", async () => {
  assert.equal((await call("setDishDay", { dish_id: dishId, day: ilDay(-1), portions_total: 3 }, cook.token)).error,
    "LOKMA_BAD_DAY");
  assert.equal((await call("setDishDay", { dish_id: dishId, day: today, portions_total: 3 }, shopper.token)).error,
    "LOKMA_FORBIDDEN");
  const r = await ok("setDishDay", { dish_id: dishId, day: today, portions_total: 3 }, cook.token);
  assert.deepEqual([r.portions_total, r.portions_left], [3, 3]);
  assert.deepEqual((await db.doc(`dishes/${dishId}`).get()).get("open_days"), [today]);
});

test("orders: idempotent, no overselling, own-kitchen and delivery rules", async () => {
  const base = { kitchen_id: cook.uid, for_day: today, fulfilment: "pickup" };
  assert.equal((await call("placeOrder", { ...base, items: [{ dish_id: dishId, qty: 1 }], idempotency_key: key() }, cook.token)).error,
    "LOKMA_OWN_KITCHEN");
  assert.equal((await call("placeOrder", { ...base, fulfilment: "delivery", items: [{ dish_id: dishId, qty: 1 }], idempotency_key: key() }, shopper.token)).error,
    "LOKMA_ADDRESS_REQUIRED");

  const k = key();
  const a = await ok("placeOrder", { ...base, items: [{ dish_id: dishId, qty: 1 }, { dish_id: dishId, qty: 1 }], idempotency_key: k }, shopper.token);
  const b = await ok("placeOrder", { ...base, items: [{ dish_id: dishId, qty: 2 }], idempotency_key: k }, shopper.token);
  assert.equal(a.id, b.id, "retry returns the same order");
  assert.equal(a.total_agorot, 9000);
  assert.equal(a.items[0].qty, 2, "duplicate lines merged");
  assert.equal(a.status, "sent");
  assert.ok(a.number >= 1);
  assert.equal((await db.doc(`dishes/${dishId}`).get()).get("days")[today].left, 1);

  assert.equal((await call("placeOrder", { ...base, items: [{ dish_id: dishId, qty: 2 }], idempotency_key: key() }, shopper2.token)).error,
    `LOKMA_SOLD_OUT:${dishId}:1`);
  assert.equal((await call("setDishDay", { dish_id: dishId, day: today, portions_total: 1 }, cook.token)).error,
    "LOKMA_BELOW_SOLD:2");

  // Cancel by the customer while 'sent' gives the portions back.
  await ok("setOrderStatus", { order_id: a.id, to: "cancelled" }, shopper.token);
  assert.equal((await db.doc(`dishes/${dishId}`).get()).get("days")[today].left, 3);
  const events = await db.collection(`orders/${a.id}/events`).get();
  assert.equal(events.size, 2);
});

test("concurrency: 6 customers race for 3 portions, exactly 3 win", async () => {
  await ok("setDishDay", { dish_id: dishId, day: ilDay(1), portions_total: 3 }, cook.token);
  const users = [shopper, shopper2, shopper, shopper2, shopper, shopper2];
  const results = await Promise.all(users.map((u) => call("placeOrder", {
    kitchen_id: cook.uid, for_day: ilDay(1), fulfilment: "pickup", items: [{ dish_id: dishId, qty: 1 }], idempotency_key: key(),
  }, u.token)));
  const won = results.filter((r) => r.data).length;
  assert.equal(won, 3);
  shopper2Ordered = results.some((r, i) => r.data && users[i] === shopper2);
  assert.ok(results.filter((r) => r.error).every((r) => r.error.startsWith("LOKMA_SOLD_OUT")));
  assert.equal((await db.doc(`dishes/${dishId}`).get()).get("days")[ilDay(1)].left, 0);
});

test("status flow, pickup address privacy, chat parties, review and rating", async () => {
  await ok("setDishDay", { dish_id: dishId, day: today, portions_total: 5 }, cook.token);
  const o = await ok("placeOrder", {
    kitchen_id: cook.uid, for_day: today, fulfilment: "pickup", items: [{ dish_id: dishId, qty: 1 }], idempotency_key: key(),
  }, shopper.token);

  assert.equal((await ok("getPickupAddress", { order_id: o.id }, shopper.token)).address, null, "hidden before accept");
  assert.equal((await call("setOrderStatus", { order_id: o.id, to: "accepted" }, shopper.token)).error,
    "LOKMA_BAD_TRANSITION:sent->accepted");
  assert.equal((await call("setOrderStatus", { order_id: o.id, to: "accepted" }, shopper2.token)).error, "LOKMA_FORBIDDEN");
  await ok("setOrderStatus", { order_id: o.id, to: "accepted" }, cook.token);
  assert.equal((await ok("getPickupAddress", { order_id: o.id }, shopper.token)).address, "شارع 1، الناصرة");
  assert.equal((await ok("getPickupAddress", { order_id: o.id }, shopper2.token)).address, null);

  assert.equal((await call("submitReview", { order_id: o.id, stars: 5 }, shopper.token)).error, "LOKMA_NOT_PICKED_UP");
  await ok("setOrderStatus", { order_id: o.id, to: "ready" }, cook.token);
  await ok("setOrderStatus", { order_id: o.id, to: "picked_up" }, cook.token);
  assert.equal((await call("submitReview", { order_id: o.id, stars: 5 }, shopper2.token)).error, "LOKMA_FORBIDDEN");
  const r = await ok("submitReview", { order_id: o.id, stars: 4, comment: "طيب" }, shopper.token);
  assert.equal(r.order_id, o.id);
  const review = await db.doc(`reviews/${o.id}`).get();
  assert.equal(review.get("customer_id"), undefined, "who wrote it is not stored");
  const k = await db.doc(`kitchens/${cook.uid}`).get();
  assert.deepEqual([k.get("rating_avg"), k.get("rating_count")], [4, 1]);

  const rep = await ok("submitReport", { order_id: o.id, reason: "late", body: "تأخر" }, shopper.token);
  assert.equal(rep.order_number, o.number);
  assert.equal((await call("submitReport", { order_id: o.id, reason: "late" }, shopper2.token)).error, "LOKMA_FORBIDDEN");
  await ok("adminResolveReport", { report_id: rep.id, note: "تم" }, admin.token);
  assert.equal((await db.doc(`reports/${rep.id}`).get()).get("status"), "resolved");
});

test("admin: overview, kitchens with address, monthly statement", async () => {
  assert.equal((await call("adminOverview", {}, shopper.token)).error, "LOKMA_FORBIDDEN");
  const ov = await ok("adminOverview", {}, admin.token);
  assert.equal(ov.approved_kitchens, 1);
  assert.equal(ov.customers, shopper2Ordered ? 2 : 1);
  const ks = await ok("adminKitchens", {}, admin.token);
  assert.equal(ks[0].address, "شارع 1، الناصرة");
  assert.ok(ks[0].dish_count >= 1);
  const st = await ok("adminMonthlyStatement", { month: `${today.slice(0, 7)}-01`, fee_bps: 1000 }, admin.token);
  assert.equal(st[0].completed_orders, 1);
  assert.equal(st[0].gross_agorot, 4500);
  assert.equal(st[0].fee_agorot, 450);
});

test("stale 'sent' orders from past days are cancelled automatically", async () => {
  const ref = db.collection("orders").doc();
  await ref.set({ status: "sent", for_day: ilDay(-2), kitchen_id: cook.uid, customer_id: shopper.uid, items: [] });
  const { expireStale } = await import("../lib/orders.js");
  assert.ok((await expireStale()) >= 1);
  const o = await ref.get();
  assert.deepEqual([o.get("status"), o.get("cancelled_from")], ["cancelled", "sent"]);
});

test("suspending a kitchen hides its dishes and stops orders; approving brings them back", async () => {
  const hiddenDish = await ok("saveDish", {
    name: "مخفي", price_agorot: 3000, allergens_confirmed: true, is_active: false,
  }, cook.token);
  await ok("setDishDay", { dish_id: dishId, day: ilDay(3), portions_total: 2 }, cook.token);
  const order = () => call("placeOrder", {
    kitchen_id: cook.uid, for_day: ilDay(3), fulfilment: "pickup", items: [{ dish_id: dishId, qty: 1 }], idempotency_key: key(),
  }, shopper.token);
  const isPublic = async (d) => (await db.doc(`dishes/${d}`).get()).get("is_public");

  assert.equal((await call("adminSetKitchenStatus", { kitchen_id: cook.uid, status: "suspended" }, cook.token)).error, "LOKMA_FORBIDDEN");
  await ok("adminSetKitchenStatus", { kitchen_id: cook.uid, status: "suspended" }, admin.token);
  assert.equal(await isPublic(dishId), false);
  assert.equal((await order()).error, "LOKMA_KITCHEN_UNAVAILABLE");
  // Saving a dish while suspended does not bring it back.
  await ok("setDishActive", { dish_id: dishId, active: true }, cook.token);
  assert.equal(await isPublic(dishId), false);

  await ok("adminSetKitchenStatus", { kitchen_id: cook.uid, status: "approved" }, admin.token);
  assert.equal(await isPublic(dishId), true);
  assert.equal(await isPublic(hiddenDish.id), false, "what the cook hid stays hidden");
  assert.equal((await order()).data.status, "sent");
});

test("deleting a dish: never ordered goes away, ordered is only hidden", async () => {
  const dish = async () => {
    const d = await ok("saveDish", { name: "للحذف", price_agorot: 3000, allergens_confirmed: true }, cook.token);
    await ok("setDishDay", { dish_id: d.id, day: ilDay(3), portions_total: 2 }, cook.token);
    return d.id;
  };
  const fresh = await dish();
  assert.equal((await call("deleteDish", { dish_id: fresh }, shopper.token)).error, "LOKMA_FORBIDDEN");
  assert.deepEqual(await ok("deleteDish", { dish_id: fresh }, cook.token), { ok: true, hidden: false });
  assert.equal((await db.doc(`dishes/${fresh}`).get()).exists, false);

  const ordered = await dish();
  const o = await ok("placeOrder", {
    kitchen_id: cook.uid, for_day: ilDay(3), fulfilment: "pickup", items: [{ dish_id: ordered, qty: 1 }], idempotency_key: key(),
  }, shopper.token);
  assert.deepEqual(await ok("deleteDish", { dish_id: ordered }, cook.token), { ok: true, hidden: true });
  const after = await db.doc(`dishes/${ordered}`).get();
  assert.deepEqual([after.get("is_active"), after.get("is_public")], [false, false]);
  // The open order still works: cancelling gives the portion back.
  await ok("setOrderStatus", { order_id: o.id, to: "accepted" }, cook.token);
  await ok("setOrderStatus", { order_id: o.id, to: "cancelled" }, cook.token);
  assert.equal((await db.doc(`dishes/${ordered}`).get()).get("days")[ilDay(3)].left, 2);
});

test("sales history skips days set to 0 portions", async () => {
  const ref = db.collection("dishes").doc();
  await ref.set({
    kitchen_id: "stats-cook", name: "x",
    days: { [ilDay(-7)]: { total: 10, left: 0 }, [ilDay(-14)]: { total: 0, left: 0 } },
  });
  const { salesStats } = await import("../lib/f6_forecast/forecast.js");
  const rows = await salesStats("stats-cook");
  assert.deepEqual(rows.map((r) => [r.days_cooked, r.portions_sold]), [[1, 10]]);
});

test("AI answers (from Gemini or the rules) and respects ownership", async () => {
  const s = await ok("ai", { action: "search", query: "بدي مقلوبة بأقل من 50 شيكل", day: today });
  if (!HAS_GEMINI) assert.equal(s.ai, false);
  assert.ok(s.results.some((r) => r.dish_id === dishId));
  const f = await ok("ai", { action: "forecast", locale: "ar" }, cook.token);
  assert.ok(Array.isArray(f.rows));
  assert.equal((await call("ai", { action: "forecast" }, shopper.token)).error, "LOKMA_FORBIDDEN");
  const d = await ok("ai", { action: "draft", name: "كنافة", notes: "جبنة", locale: "ar" }, cook.token);
  assert.ok(d.allergens.includes("dairy"));
  const e = await ok("ai", { action: "explain", dish_id: dishId, locale: "ar" });
  if (!HAS_GEMINI) assert.equal(e.ai, false);
  else assert.equal(typeof e.ai, "boolean");
});

test("account deletion: refused with open orders, then erases personal data", async () => {
  const temp = await login("cook2@lokma.test", "102102"); // a fresh customer with no other orders
  await ok("setDishDay", { dish_id: dishId, day: ilDay(2), portions_total: 2 }, cook.token);
  const o = await ok("placeOrder", {
    kitchen_id: cook.uid, for_day: ilDay(2), fulfilment: "delivery", delivery_address: "بيتي", items: [{ dish_id: dishId, qty: 1 }],
    idempotency_key: key(),
  }, temp.token);
  assert.equal((await call("deleteAccount", {}, temp.token)).error, "LOKMA_OPEN_ORDERS");
  await ok("setOrderStatus", { order_id: o.id, to: "rejected" }, cook.token);
  assert.deepEqual(await ok("deleteAccount", {}, temp.token), { ok: true });
  const order = await db.doc(`orders/${o.id}`).get();
  assert.deepEqual([order.get("customer_id"), order.get("customer_name"), order.get("delivery_address")], [null, "", "—"]);
  assert.equal((await db.doc(`profiles/${temp.uid}`).get()).exists, false);

  // The cook's kitchen is closed and stripped when the cook leaves.
  for (const d of (await db.collection("orders").where("kitchen_id", "==", cook.uid).where("status", "in", ["sent", "accepted", "ready"]).get()).docs) {
    await call("setOrderStatus", { order_id: d.id, to: d.get("status") === "sent" ? "rejected" : "cancelled" }, cook.token);
  }
  await ok("deleteAccount", {}, cook.token);
  const k = await db.doc(`kitchens/${cook.uid}`).get();
  assert.deepEqual([k.get("status"), k.get("owner_id"), k.get("name")], ["suspended", null, "مطبخ محذوف"]);
  assert.equal((await db.doc(`dishes/${dishId}`).get()).get("is_public"), false);
});
