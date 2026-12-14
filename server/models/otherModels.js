// Smaller collections: chat messages, reviews, problem reports, AI usage, counters.
import mongoose from "mongoose";
import { REPORT_REASONS, REPORT_STATUSES } from "./enums.js";
import { cleanJson } from "./plugins.js";

const { ObjectId } = mongoose.Schema.Types;

// Chat: one thread per order, between the customer and the kitchen.
const messageSchema = new mongoose.Schema(
  {
    order: { type: ObjectId, ref: "orders", required: true },
    sender: { type: ObjectId, ref: "users", default: null },
    body: { type: String, required: true, trim: true, minlength: 1, maxlength: 1000 },
  },
  { timestamps: { createdAt: true, updatedAt: false } },
);
messageSchema.index({ order: 1, createdAt: 1 });
messageSchema.plugin(cleanJson);
export const Message = mongoose.model("messages", messageSchema);

// One review per picked-up order. Public, but who wrote it is not shown.
const reviewSchema = new mongoose.Schema(
  {
    order: { type: ObjectId, ref: "orders", required: true, unique: true },
    kitchen: { type: ObjectId, ref: "kitchens", required: true },
    customer: { type: ObjectId, ref: "users", default: null, select: false },
    stars: { type: Number, required: true, min: 1, max: 5, validate: Number.isInteger },
    comment: { type: String, trim: true, maxlength: 500, default: "" },
  },
  { timestamps: true },
);
reviewSchema.index({ kitchen: 1, createdAt: -1 });
reviewSchema.plugin(cleanJson);
export const Review = mongoose.model("reviews", reviewSchema);

const reportSchema = new mongoose.Schema(
  {
    reporter: { type: ObjectId, ref: "users", default: null },
    order: { type: ObjectId, ref: "orders", default: null },
    kitchen: { type: ObjectId, ref: "kitchens", default: null },
    reason: { type: String, enum: REPORT_REASONS, required: true },
    body: { type: String, trim: true, maxlength: 1000, default: "" },
    status: { type: String, enum: REPORT_STATUSES, default: "open" },
    adminNote: { type: String, trim: true, maxlength: 1000, default: "" },
    resolvedAt: { type: Date, default: null },
    resolvedBy: { type: ObjectId, ref: "users", default: null },
  },
  { timestamps: { createdAt: true, updatedAt: false } },
);
reportSchema.index({ status: 1, createdAt: -1 });
reportSchema.plugin(cleanJson);
export const Report = mongoose.model("reports", reportSchema);

// AI calls per user (or all guests together) per day, to keep Gemini inside the budget.
const aiUsageSchema = new mongoose.Schema({
  key: { type: String, required: true },
  day: { type: String, required: true },
  calls: { type: Number, default: 0 },
});
aiUsageSchema.index({ key: 1, day: 1 }, { unique: true });
export const AiUsage = mongoose.model("ai_usage", aiUsageSchema);

// Running numbers, e.g. the order number customers and cooks talk about.
const counterSchema = new mongoose.Schema({ _id: String, seq: { type: Number, default: 0 } });
export const Counter = mongoose.model("counters", counterSchema);

export async function nextNumber(name) {
  const c = await Counter.findOneAndUpdate(
    { _id: name },
    { $inc: { seq: 1 } },
    { upsert: true, returnDocument: "after" },
  );
  return c.seq;
}
