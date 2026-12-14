// Who may see and change what. This replaces the Row Level Security policies of the
// Supabase version: every controller goes through these checks.
import mongoose from "mongoose";
import Kitchen from "../models/kitchenModel.js";
import Dish from "../models/dishModel.js";
import Order from "../models/orderModel.js";
import { fail } from "../middleware/errors.js";

export function objectId(value, code = "LOKMA_NOT_FOUND", status = 404) {
  if (!mongoose.isValidObjectId(value)) fail(code, status);
  return new mongoose.Types.ObjectId(String(value));
}

export const sameId = (a, b) => a != null && b != null && String(a) === String(b);

/** The signed-in user's kitchen, or null. */
export function myKitchen(user, { withPrivate = false } = {}) {
  if (!user) return null;
  const q = Kitchen.findOne({ owner: user._id });
  return withPrivate ? q.select("+privateInfo") : q;
}

export async function requireMyKitchen(user, opts) {
  const k = await myKitchen(user, opts);
  if (!k) fail("LOKMA_NO_KITCHEN", 404);
  return k;
}

/** A kitchen anyone may see: approved, or the viewer owns it, or the viewer is an admin. */
export function canSeeKitchen(kitchen, user) {
  return kitchen.status === "approved" || sameId(kitchen.owner, user?._id) || !!user?.isAdmin;
}

/** A dish is public (orderable) when it is active, allergen-confirmed and its kitchen is approved. */
export function dishIsPublic(dish, kitchen) {
  return dish.isActive && dish.allergensConfirmedAt != null && kitchen?.status === "approved";
}

export async function loadDishForOwner(user, dishId) {
  const dish = await Dish.findById(objectId(dishId));
  if (!dish) fail("LOKMA_NOT_FOUND", 404);
  const kitchen = await Kitchen.findById(dish.kitchen);
  if (!kitchen || !sameId(kitchen.owner, user._id)) fail("LOKMA_FORBIDDEN", 403);
  return { dish, kitchen };
}

/** Loads an order the user takes part in (customer or kitchen owner) or that an admin views. */
export async function loadOrderForParty(user, orderId) {
  const order = await Order.findById(objectId(orderId));
  if (!order) fail("LOKMA_NOT_FOUND", 404);
  const kitchen = await Kitchen.findById(order.kitchen);
  const isCustomer = sameId(order.customer, user._id);
  const isCook = sameId(kitchen?.owner, user._id);
  if (!isCustomer && !isCook && !user.isAdmin) fail("LOKMA_NOT_FOUND", 404);
  return { order, kitchen, isCustomer, isCook };
}

/** Only these fields are taken from a request body; everything else is ignored. */
export function pick(body, fields) {
  const out = {};
  for (const f of fields) if (body && body[f] !== undefined) out[f] = body[f];
  return out;
}
