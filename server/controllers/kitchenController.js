import Kitchen from "../models/kitchenModel.js";
import Dish from "../models/dishModel.js";
import DishDay from "../models/dishDayModel.js";
import { Review } from "../models/otherModels.js";
import { fail } from "../middleware/errors.js";
import { canSeeKitchen, dishIsPublic, myKitchen, objectId, pick, requireMyKitchen, sameId } from "../services/access.js";
import { ilDay, ilToday, isDay } from "../services/dates.js";

const EDITABLE = ["name", "bio", "town", "approxLat", "approxLng", "delivers", "deliveryFeeAgorot", "photoPath"];

function privateFrom(body, current = {}) {
  if (body?.address === undefined && body?.pickupNotes === undefined) return undefined;
  return {
    address: body.address ?? current.address,
    pickupNotes: body.pickupNotes ?? current.pickupNotes ?? "",
  };
}

// GET /kitchens?town= → approved kitchens
export const listKitchens = async (req, res) => {
  const filter = { status: "approved" };
  if (typeof req.query.town === "string" && req.query.town) filter.town = req.query.town;
  res.json(await Kitchen.find(filter).sort({ ratingAvg: -1 }).limit(200));
};

// POST /kitchens → open my kitchen (waits for admin approval)
export const createKitchen = async (req, res) => {
  if (await myKitchen(req.user)) fail("LOKMA_KITCHEN_EXISTS", 409);
  const data = pick(req.body, EDITABLE);
  const privateInfo = privateFrom(req.body);
  if (!privateInfo?.address) fail("LOKMA_BAD_INPUT", 400, { address: "address is required" });
  const kitchen = await Kitchen.create({ ...data, privateInfo, owner: req.user._id, status: "pending" });
  res.status(201).json(await Kitchen.findById(kitchen._id).select("+privateInfo"));
};

// GET /kitchens/mine
export const getMyKitchen = async (req, res) => {
  res.json(await requireMyKitchen(req.user, { withPrivate: true }));
};

// PATCH /kitchens/mine (status and rating are not editable here)
export const updateMyKitchen = async (req, res) => {
  const kitchen = await requireMyKitchen(req.user, { withPrivate: true });
  Object.assign(kitchen, pick(req.body, EDITABLE));
  const privateInfo = privateFrom(req.body, kitchen.privateInfo ?? {});
  if (privateInfo) kitchen.privateInfo = privateInfo;
  await kitchen.save();
  res.json(kitchen);
};

// GET /kitchens/mine/dishes → all my dishes with their portions from today for 8 days
export const getMyDishes = async (req, res) => {
  const kitchen = await requireMyKitchen(req.user);
  const dishes = await Dish.find({ kitchen: kitchen._id }).sort({ createdAt: -1 });
  const days = await DishDay.find({ kitchen: kitchen._id, day: { $gte: ilToday(), $lte: ilDay(7) } }).sort({ day: 1 });
  res.json(
    dishes.map((d) => ({
      ...d.toJSON(),
      days: days.filter((x) => sameId(x.dish, d._id)),
    })),
  );
};

// GET /kitchens/:id
export const getKitchen = async (req, res) => {
  const kitchen = await Kitchen.findById(objectId(req.params.id));
  if (!kitchen || !canSeeKitchen(kitchen, req.user)) fail("LOKMA_NOT_FOUND", 404);
  res.json(kitchen);
};

// GET /kitchens/:id/dishes?day= → the kitchen's dishes for a day (public ones; the owner sees all)
export const getKitchenDishes = async (req, res) => {
  const kitchen = await Kitchen.findById(objectId(req.params.id));
  if (!kitchen || !canSeeKitchen(kitchen, req.user)) fail("LOKMA_NOT_FOUND", 404);
  const day = isDay(req.query.day) ? req.query.day : ilToday();
  const isOwner = sameId(kitchen.owner, req.user?._id) || req.user?.isAdmin;
  const dishes = await Dish.find({ kitchen: kitchen._id });
  const days = await DishDay.find({ kitchen: kitchen._id, day });
  const dayOf = new Map(days.map((d) => [String(d.dish), d]));
  res.json(
    dishes
      .filter((d) => isOwner || dishIsPublic(d, kitchen))
      .map((d) => ({ dish: d, day: dayOf.get(String(d._id)) ?? null })),
  );
};

// GET /kitchens/:id/reviews?limit= (who wrote a review is never sent)
export const getKitchenReviews = async (req, res) => {
  const kitchen = await Kitchen.findById(objectId(req.params.id));
  if (!kitchen || !canSeeKitchen(kitchen, req.user)) fail("LOKMA_NOT_FOUND", 404);
  const limit = Math.min(Math.max(Number(req.query.limit) || 20, 1), 100);
  res.json(await Review.find({ kitchen: kitchen._id }).sort({ createdAt: -1 }).limit(limit));
};
