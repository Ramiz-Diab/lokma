import mongoose from "mongoose";
import { FULFILMENTS, ORDER_STATUSES } from "./enums.js";
import { cleanJson } from "./plugins.js";

const { ObjectId } = mongoose.Schema.Types;

const orderItemSchema = new mongoose.Schema(
  {
    dish: { type: ObjectId, ref: "dishes", required: true },
    dishName: { type: String, required: true },
    qty: { type: Number, required: true, min: 1, max: 50 },
    unitPriceAgorot: { type: Number, required: true, min: 0 },
  },
  { _id: false },
);

// Every status change is kept, so no order is ever lost or changed without a trace.
const orderEventSchema = new mongoose.Schema(
  {
    actor: { type: ObjectId, ref: "users", default: null },
    from: { type: String, enum: [...ORDER_STATUSES, null], default: null },
    to: { type: String, enum: ORDER_STATUSES, required: true },
    at: { type: Date, default: Date.now },
  },
  { _id: false },
);

const orderSchema = new mongoose.Schema(
  {
    number: { type: Number, required: true, unique: true },
    // Null after the customer deletes their account; the record stays for bookkeeping.
    customer: { type: ObjectId, ref: "users", default: null },
    customerName: { type: String, default: "" },
    kitchen: { type: ObjectId, ref: "kitchens", required: true },
    forDay: { type: String, required: true, match: /^\d{4}-\d{2}-\d{2}$/ },
    fulfilment: { type: String, enum: FULFILMENTS, required: true },
    deliveryAddress: { type: String, maxlength: 300, default: null },
    note: { type: String, maxlength: 300, default: "" },
    status: { type: String, enum: ORDER_STATUSES, default: "sent" },
    subtotalAgorot: { type: Number, required: true, min: 0 },
    deliveryFeeAgorot: { type: Number, default: 0, min: 0 },
    totalAgorot: { type: Number, required: true, min: 0 },
    idempotencyKey: { type: String, required: true },
    items: { type: [orderItemSchema], validate: (v) => v.length >= 1 && v.length <= 20 },
    events: { type: [orderEventSchema], default: [] },
  },
  { timestamps: true },
);
// A retried "place order" with the same key returns the first order instead of a second one.
orderSchema.index(
  { customer: 1, idempotencyKey: 1 },
  { unique: true, partialFilterExpression: { customer: { $type: "objectId" } } },
);
orderSchema.index({ kitchen: 1, status: 1, forDay: 1 });
orderSchema.index({ customer: 1, createdAt: -1 });
orderSchema.plugin(cleanJson);

const Order = mongoose.model("orders", orderSchema);
export default Order;
