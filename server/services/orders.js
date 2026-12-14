// Order rules (the place_order / set_order_status / set_dish_day functions of the
// Supabase version):
//   1. No overselling: portions are taken with one atomic, conditional update per dish
//      and day ("only if at least qty are left"). If any line fails, the lines already
//      taken are given back before the error is returned.
//   2. No duplicate orders: a retry with the same idempotency key returns the first order.
//   3. Every status change is logged in order.events.
import Kitchen from "../models/kitchenModel.js";
import Dish from "../models/dishModel.js";
import DishDay from "../models/dishDayModel.js";
import Order from "../models/orderModel.js";
import { nextNumber } from "../models/otherModels.js";
import { fail } from "../middleware/errors.js";
import { inOrderWindow, ilToday } from "./dates.js";
import { objectId, sameId } from "./access.js";

const giveBack = (dish, day, qty) =>
  DishDay.updateOne({ dish, day }, [
    { $set: { portionsLeft: { $min: ["$portionsTotal", { $add: ["$portionsLeft", qty] }] } } },
  ], { updatePipeline: true });

export async function placeOrder(user, body) {
  const key = String(body?.idempotencyKey ?? "");
  if (key.length < 8 || key.length > 100) fail("LOKMA_BAD_INPUT", 400, { idempotencyKey: "8-100 characters" });

  const existing = await Order.findOne({ customer: user._id, idempotencyKey: key });
  if (existing) return { order: existing, created: false };

  const kitchen = await Kitchen.findById(objectId(body.kitchenId, "LOKMA_KITCHEN_UNAVAILABLE", 400));
  if (!kitchen || kitchen.status !== "approved") fail("LOKMA_KITCHEN_UNAVAILABLE");
  if (sameId(kitchen.owner, user._id)) fail("LOKMA_OWN_KITCHEN");

  const forDay = body.forDay;
  if (!inOrderWindow(forDay)) fail("LOKMA_BAD_DAY");

  const fulfilment = body.fulfilment ?? "pickup";
  let fee = 0;
  let deliveryAddress = null;
  if (fulfilment === "delivery") {
    if (!kitchen.delivers) fail("LOKMA_NO_DELIVERY");
    deliveryAddress = String(body.deliveryAddress ?? "").trim().slice(0, 300);
    if (!deliveryAddress) fail("LOKMA_ADDRESS_REQUIRED");
    fee = kitchen.deliveryFeeAgorot;
  } else if (fulfilment !== "pickup") {
    fail("LOKMA_BAD_INPUT", 400, { fulfilment: "pickup or delivery" });
  }

  const lines = Array.isArray(body.items) ? body.items : [];
  if (lines.length === 0 || lines.length > 20) fail("LOKMA_BAD_ITEMS");
  // Merge repeated dishes, then work in a fixed order.
  const merged = new Map();
  for (const l of lines) {
    const id = String(objectId(l?.dishId, "LOKMA_BAD_ITEMS", 400));
    const qty = Number(l?.qty);
    if (!Number.isInteger(qty) || qty < 1) fail("LOKMA_BAD_QTY");
    merged.set(id, (merged.get(id) ?? 0) + qty);
  }
  for (const qty of merged.values()) if (qty > 50) fail("LOKMA_BAD_QTY");
  const ids = [...merged.keys()].sort();

  const dishes = await Dish.find({ _id: { $in: ids } });
  const byId = new Map(dishes.map((d) => [String(d._id), d]));
  for (const id of ids) {
    const d = byId.get(id);
    if (!d || !sameId(d.kitchen, kitchen._id) || !d.isActive || !d.allergensConfirmedAt) {
      fail("LOKMA_DISH_UNAVAILABLE", 409, { dishId: id });
    }
  }

  const taken = [];
  try {
    for (const id of ids) {
      const qty = merged.get(id);
      const row = await DishDay.findOneAndUpdate(
        { dish: id, day: forDay, portionsLeft: { $gte: qty } },
        { $inc: { portionsLeft: -qty } },
      );
      if (!row) {
        const now = await DishDay.findOne({ dish: id, day: forDay });
        fail("LOKMA_SOLD_OUT", 409, { dishId: id, left: now?.portionsLeft ?? 0 });
      }
      taken.push([id, qty]);
    }

    const items = ids.map((id) => ({
      dish: id,
      dishName: byId.get(id).name,
      qty: merged.get(id),
      unitPriceAgorot: byId.get(id).priceAgorot,
    }));
    const subtotal = items.reduce((s, i) => s + i.qty * i.unitPriceAgorot, 0);
    const order = await Order.create({
      number: await nextNumber("order"),
      customer: user._id,
      customerName: user.fullName ?? "",
      kitchen: kitchen._id,
      forDay,
      fulfilment,
      deliveryAddress,
      note: String(body.note ?? "").slice(0, 300),
      subtotalAgorot: subtotal,
      deliveryFeeAgorot: fee,
      totalAgorot: subtotal + fee,
      idempotencyKey: key,
      items,
      events: [{ actor: user._id, from: null, to: "sent" }],
    });
    return { order, created: true };
  } catch (err) {
    await Promise.all(taken.map(([id, qty]) => giveBack(id, forDay, qty)));
    // Two requests with the same key raced: the other one won, return its order.
    if (err?.code === 11000 && err?.keyPattern?.idempotencyKey) {
      const first = await Order.findOne({ customer: user._id, idempotencyKey: key });
      if (first) return { order: first, created: false };
    }
    throw err;
  }
}

const COOK_MOVES = new Set([
  "sent>accepted", "sent>rejected", "accepted>ready", "accepted>cancelled", "ready>picked_up", "ready>cancelled",
]);

export async function setOrderStatus(user, orderId, to) {
  const order = await Order.findById(objectId(orderId));
  if (!order) fail("LOKMA_NOT_FOUND", 404);
  const kitchen = await Kitchen.findById(order.kitchen);
  const from = order.status;

  let allowed;
  if (sameId(kitchen?.owner, user._id)) allowed = COOK_MOVES.has(`${from}>${to}`);
  else if (sameId(order.customer, user._id)) allowed = from === "sent" && to === "cancelled";
  else if (user.isAdmin) allowed = to === "cancelled" && ["sent", "accepted", "ready"].includes(from);
  else fail("LOKMA_NOT_FOUND", 404);
  if (!allowed) fail("LOKMA_BAD_TRANSITION", 409, { from, to });

  // Only moves the order if nobody changed it in the meantime.
  const updated = await Order.findOneAndUpdate(
    { _id: order._id, status: from },
    { $set: { status: to }, $push: { events: { actor: user._id, from, to } } },
    { returnDocument: "after" },
  );
  if (!updated) fail("LOKMA_CONFLICT", 409);

  // Food not cooked yet: the portions go back on the menu.
  if (["rejected", "cancelled"].includes(to) && ["sent", "accepted"].includes(from)) {
    await Promise.all(order.items.map((i) => giveBack(i.dish, order.forDay, i.qty)));
  }
  return updated;
}

/** The cook sets the portions for a day. Portions already sold are kept. */
export async function setDishDay(dish, kitchen, day, portionsTotal) {
  if (!inOrderWindow(day)) fail("LOKMA_BAD_DAY");
  const total = Number(portionsTotal);
  if (!Number.isInteger(total) || total < 0 || total > 500) fail("LOKMA_BAD_PORTIONS");

  for (let attempt = 0; attempt < 3; attempt++) {
    const sold = { $subtract: ["$portionsTotal", "$portionsLeft"] };
    const row = await DishDay.findOneAndUpdate(
      { dish: dish._id, day, $expr: { $gte: [total, sold] } },
      [{ $set: { portionsLeft: { $subtract: [total, sold] }, portionsTotal: total } }],
      { returnDocument: "after", updatePipeline: true },
    );
    if (row) return row;

    const current = await DishDay.findOne({ dish: dish._id, day });
    if (current) fail("LOKMA_BELOW_SOLD", 409, { sold: current.portionsTotal - current.portionsLeft });
    try {
      return await DishDay.create({ dish: dish._id, kitchen: kitchen._id, day, portionsTotal: total, portionsLeft: total });
    } catch (err) {
      if (err?.code !== 11000) throw err; // created at the same moment by another request: try again
    }
  }
  fail("LOKMA_CONFLICT", 409);
}

/** Orders never answered by the kitchen are cancelled once their day has passed. */
export async function expireStaleOrders() {
  const stale = await Order.find({ status: "sent", forDay: { $lt: ilToday() } }, { _id: 1 });
  let n = 0;
  for (const { _id } of stale) {
    const r = await Order.updateOne(
      { _id, status: "sent" },
      { $set: { status: "cancelled" }, $push: { events: { actor: null, from: "sent", to: "cancelled" } } },
    );
    n += r.modifiedCount;
  }
  return n;
}
