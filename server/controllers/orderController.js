import Kitchen from "../models/kitchenModel.js";
import Order from "../models/orderModel.js";
import { Message, Report, Review } from "../models/otherModels.js";
import { ORDER_STATUSES, REPORT_REASONS } from "../models/enums.js";
import { fail } from "../middleware/errors.js";
import { loadOrderForParty, requireMyKitchen } from "../services/access.js";
import { isDay } from "../services/dates.js";
import { placeOrder, setOrderStatus } from "../services/orders.js";

const KITCHEN_SUMMARY = "name town photoPath ratingAvg ratingCount delivers";

// POST /orders { kitchenId, forDay, fulfilment, items: [{ dishId, qty }], idempotencyKey, note?, deliveryAddress? }
export const createOrder = async (req, res) => {
  const { order, created } = await placeOrder(req.user, req.body);
  res.status(created ? 201 : 200).json(order);
};

// GET /orders?limit= → my orders as a customer, newest first
export const getMyOrders = async (req, res) => {
  const limit = Math.min(Math.max(Number(req.query.limit) || 50, 1), 200);
  res.json(
    await Order.find({ customer: req.user._id }).sort({ createdAt: -1 }).limit(limit).populate("kitchen", KITCHEN_SUMMARY),
  );
};

// GET /orders/kitchen?status=sent,accepted&day= → my kitchen's orders
export const getKitchenOrders = async (req, res) => {
  const kitchen = await requireMyKitchen(req.user);
  const filter = { kitchen: kitchen._id };
  if (typeof req.query.status === "string" && req.query.status) {
    const statuses = req.query.status.split(",").filter((s) => ORDER_STATUSES.includes(s));
    filter.status = { $in: statuses };
  }
  if (isDay(req.query.day)) filter.forDay = req.query.day;
  res.json(await Order.find(filter).sort({ forDay: 1, createdAt: 1 }).limit(500));
};

// GET /orders/:id
export const getOrder = async (req, res) => {
  const { order } = await loadOrderForParty(req.user, req.params.id);
  res.json(await order.populate("kitchen", KITCHEN_SUMMARY));
};

// PATCH /orders/:id/status { to }
export const changeStatus = async (req, res) => {
  const to = req.body?.to;
  if (!ORDER_STATUSES.includes(to)) fail("LOKMA_BAD_INPUT", 400, { to: ORDER_STATUSES.join(", ") });
  res.json(await setOrderStatus(req.user, req.params.id, to));
};

// GET /orders/:id/pickup-address → only for the customer once accepted/ready, and the cook
export const getPickupAddress = async (req, res) => {
  const { order, isCustomer, isCook } = await loadOrderForParty(req.user, req.params.id);
  const allowed = isCook || (isCustomer && ["accepted", "ready"].includes(order.status));
  if (!allowed) fail("LOKMA_FORBIDDEN", 403);
  const kitchen = await Kitchen.findById(order.kitchen).select("+privateInfo");
  res.json({ address: kitchen?.privateInfo?.address ?? null, pickupNotes: kitchen?.privateInfo?.pickupNotes ?? "" });
};

// GET /orders/:id/messages
export const getMessages = async (req, res) => {
  const { order } = await loadOrderForParty(req.user, req.params.id);
  res.json(await Message.find({ order: order._id }).sort({ createdAt: 1 }).limit(500));
};

// POST /orders/:id/messages { body }
export const sendMessage = async (req, res) => {
  const { order, isCustomer, isCook } = await loadOrderForParty(req.user, req.params.id);
  if (!isCustomer && !isCook) fail("LOKMA_FORBIDDEN", 403);
  const msg = await Message.create({ order: order._id, sender: req.user._id, body: req.body?.body });
  res.status(201).json(msg);
};

// POST /orders/:id/review { stars, comment } → after pickup; writing again replaces it
export const submitReview = async (req, res) => {
  const { order, isCustomer } = await loadOrderForParty(req.user, req.params.id);
  if (!isCustomer) fail("LOKMA_FORBIDDEN", 403);
  if (order.status !== "picked_up") fail("LOKMA_NOT_PICKED_UP", 409);
  const review = await Review.findOneAndUpdate(
    { order: order._id },
    {
      $set: { stars: req.body?.stars, comment: String(req.body?.comment ?? "").slice(0, 500) },
      $setOnInsert: { kitchen: order.kitchen, customer: req.user._id },
    },
    { upsert: true, returnDocument: "after", runValidators: true },
  );
  const [s] = await Review.aggregate([
    { $match: { kitchen: order.kitchen } },
    { $group: { _id: null, avg: { $avg: "$stars" }, count: { $sum: 1 } } },
  ]);
  await Kitchen.updateOne(
    { _id: order.kitchen },
    { $set: { ratingAvg: Math.round((s?.avg ?? 0) * 100) / 100, ratingCount: s?.count ?? 0 } },
  );
  res.json(review);
};

// POST /orders/:id/report { reason, body }
export const submitReport = async (req, res) => {
  const { order, isCustomer, isCook } = await loadOrderForParty(req.user, req.params.id);
  if (!isCustomer && !isCook) fail("LOKMA_FORBIDDEN", 403);
  if (!REPORT_REASONS.includes(req.body?.reason)) fail("LOKMA_BAD_INPUT", 400, { reason: REPORT_REASONS.join(", ") });
  const report = await Report.create({
    reporter: req.user._id,
    order: order._id,
    kitchen: order.kitchen,
    reason: req.body.reason,
    body: String(req.body?.body ?? "").slice(0, 1000),
  });
  res.status(201).json(report);
};
