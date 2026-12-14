import User from "../models/userModel.js";
import Kitchen from "../models/kitchenModel.js";
import Dish from "../models/dishModel.js";
import Order from "../models/orderModel.js";
import { Message, Report, Review } from "../models/otherModels.js";
import { OPEN_ORDER_STATUSES } from "../models/enums.js";
import { fail } from "../middleware/errors.js";
import { myKitchen, pick } from "../services/access.js";

// GET /me → the user and their kitchen (if they cook)
export const getMe = async (req, res) => {
  const kitchen = await myKitchen(req.user, { withPrivate: true });
  res.json({ user: req.user, kitchen });
};

// PATCH /me { fullName, locale, town, avoidAllergens }
export const updateMe = async (req, res) => {
  const changes = pick(req.body, ["fullName", "locale", "town", "avoidAllergens"]);
  const user = await User.findByIdAndUpdate(req.user._id, changes, { returnDocument: "after", runValidators: true });
  res.json({ user });
};

// DELETE /me: personal data is erased, order records stay for bookkeeping, detached from
// the person. Refused while the user has orders in progress (as customer or cook).
export const deleteMe = async (req, res) => {
  const uid = req.user._id;
  const kitchen = await Kitchen.findOne({ owner: uid });
  const open = await Order.exists({
    status: { $in: OPEN_ORDER_STATUSES },
    $or: [{ customer: uid }, ...(kitchen ? [{ kitchen: kitchen._id }] : [])],
  });
  if (open) fail("LOKMA_OPEN_ORDERS", 409);

  await Order.updateMany({ customer: uid, deliveryAddress: { $ne: null } }, { $set: { deliveryAddress: "—" } });
  await Order.updateMany({ customer: uid }, { $set: { customerName: "", customer: null } });
  await Message.updateMany({ sender: uid }, { $set: { body: "—", sender: null } });
  await Review.updateMany({ customer: uid }, { $set: { customer: null } });
  await Report.updateMany({ reporter: uid }, { $set: { reporter: null } });
  if (kitchen) {
    await Dish.updateMany({ kitchen: kitchen._id }, { $set: { isActive: false, photoPath: null } });
    await Kitchen.updateOne(
      { _id: kitchen._id },
      {
        $set: { owner: null, status: "suspended", name: "مطبخ محذوف", bio: "", photoPath: null, approxLat: null, approxLng: null },
        $unset: { privateInfo: 1 },
      },
    );
  }
  await User.deleteOne({ _id: uid });
  res.json({ ok: true });
};
