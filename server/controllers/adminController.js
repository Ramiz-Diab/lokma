import Kitchen from "../models/kitchenModel.js";
import Order from "../models/orderModel.js";
import { Report } from "../models/otherModels.js";
import { KITCHEN_STATUSES, OPEN_ORDER_STATUSES, REPORT_STATUSES } from "../models/enums.js";
import { fail } from "../middleware/errors.js";
import { objectId } from "../services/access.js";
import { ilToday } from "../services/dates.js";

// GET /admin/overview → numbers for the admin home
export const overview = async (req, res) => {
  const [pendingKitchens, approvedKitchens, ordersToday, openOrders, openReports, customers] = await Promise.all([
    Kitchen.countDocuments({ status: "pending" }),
    Kitchen.countDocuments({ status: "approved" }),
    Order.countDocuments({ forDay: ilToday(), status: { $nin: ["rejected", "cancelled"] } }),
    Order.countDocuments({ status: { $in: OPEN_ORDER_STATUSES } }),
    Report.countDocuments({ status: "open" }),
    Order.distinct("customer", { customer: { $ne: null } }).then((x) => x.length),
  ]);
  res.json({ pendingKitchens, approvedKitchens, ordersToday, openOrders, openReports, customers });
};

// GET /admin/kitchens?status=pending → with address and the owner's email, for checking
export const listKitchens = async (req, res) => {
  const filter = KITCHEN_STATUSES.includes(req.query.status) ? { status: req.query.status } : {};
  res.json(
    await Kitchen.find(filter).select("+privateInfo").populate("owner", "email fullName").sort({ createdAt: -1 }).limit(500),
  );
};

// PATCH /admin/kitchens/:id/status { status }
export const setKitchenStatus = async (req, res) => {
  if (!KITCHEN_STATUSES.includes(req.body?.status)) fail("LOKMA_BAD_INPUT", 400, { status: KITCHEN_STATUSES.join(", ") });
  const kitchen = await Kitchen.findById(objectId(req.params.id));
  if (!kitchen) fail("LOKMA_NOT_FOUND", 404);
  // An ownerless kitchen (deleted account) can never be opened again.
  if (!kitchen.owner && req.body.status === "approved") fail("LOKMA_BAD_INPUT", 400, { status: "kitchen has no owner" });
  kitchen.status = req.body.status;
  await kitchen.save();
  res.json(kitchen);
};

// GET /admin/reports?status=open
export const listReports = async (req, res) => {
  const filter = REPORT_STATUSES.includes(req.query.status) ? { status: req.query.status } : {};
  res.json(
    await Report.find(filter)
      .populate("kitchen", "name town")
      .populate("order", "number forDay status totalAgorot")
      .sort({ createdAt: -1 })
      .limit(500),
  );
};

// PATCH /admin/reports/:id/resolve { note }
export const resolveReport = async (req, res) => {
  const report = await Report.findByIdAndUpdate(
    objectId(req.params.id),
    {
      $set: {
        status: "resolved",
        adminNote: String(req.body?.note ?? "").slice(0, 1000),
        resolvedAt: new Date(),
        resolvedBy: req.user._id,
      },
    },
    { returnDocument: "after" },
  );
  if (!report) fail("LOKMA_NOT_FOUND", 404);
  res.json(report);
};

// GET /admin/statement?month=2026-12&feeBps=0 → one row per kitchen for the month.
// The fee is on food only (not delivery), at a rate in basis points (0..3000), so the
// beta can run at 0% and a rate can be tried later without code changes.
export const monthlyStatement = async (req, res) => {
  const month = String(req.query.month ?? ilToday().slice(0, 7));
  if (!/^\d{4}-(0[1-9]|1[0-2])$/.test(month)) fail("LOKMA_BAD_INPUT", 400, { month: "YYYY-MM" });
  const feeBps = Number(req.query.feeBps ?? 0);
  if (!Number.isInteger(feeBps) || feeBps < 0 || feeBps > 3000) fail("LOKMA_BAD_INPUT", 400, { feeBps: "0..3000" });

  const [y, m] = month.split("-").map(Number);
  const next = m === 12 ? `${y + 1}-01` : `${y}-${String(m + 1).padStart(2, "0")}`;
  const picked = { $eq: ["$status", "picked_up"] };
  const rows = await Order.aggregate([
    { $match: { forDay: { $gte: `${month}-01`, $lt: `${next}-01` } } },
    {
      $group: {
        _id: "$kitchen",
        completedOrders: { $sum: { $cond: [picked, 1, 0] } },
        grossAgorot: { $sum: { $cond: [picked, "$subtotalAgorot", 0] } },
        declined: { $sum: { $cond: [{ $eq: ["$status", "rejected"] }, 1, 0] } },
        cancelled: { $sum: { $cond: [{ $eq: ["$status", "cancelled"] }, 1, 0] } },
        // A no-show: the food was ready and the order was then cancelled.
        noShows: {
          $sum: {
            $cond: [
              {
                $gt: [
                  { $size: { $filter: { input: "$events", cond: { $and: [{ $eq: ["$$this.from", "ready"] }, { $eq: ["$$this.to", "cancelled"] }] } } } },
                  0,
                ],
              },
              1,
              0,
            ],
          },
        },
      },
    },
    { $lookup: { from: "kitchens", localField: "_id", foreignField: "_id", as: "k" } },
    { $unwind: "$k" },
    { $sort: { grossAgorot: -1 } },
  ]);
  res.json({
    month,
    feeBps,
    rows: rows.map((r) => ({
      kitchenId: String(r._id),
      kitchenName: r.k.name,
      town: r.k.town,
      completedOrders: r.completedOrders,
      grossAgorot: r.grossAgorot,
      feeAgorot: Math.round((r.grossAgorot * feeBps) / 10000),
      declined: r.declined,
      cancelled: r.cancelled,
      noShows: r.noShows,
    })),
  });
};
