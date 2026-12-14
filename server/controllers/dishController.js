import Kitchen from "../models/kitchenModel.js";
import Dish from "../models/dishModel.js";
import DishDay from "../models/dishDayModel.js";
import Order from "../models/orderModel.js";
import { fail } from "../middleware/errors.js";
import { dishIsPublic, loadDishForOwner, objectId, pick, requireMyKitchen, sameId } from "../services/access.js";
import { ilDay, ilToday } from "../services/dates.js";
import { setDishDay } from "../services/orders.js";

const EDITABLE = ["name", "description", "ingredients", "priceAgorot", "tags", "allergens", "photoPath", "isActive"];
const sameList = (a = [], b = []) => [...a].sort().join() === [...b].sort().join();

// POST /dishes { ..., confirmAllergens: true }
export const createDish = async (req, res) => {
  const kitchen = await requireMyKitchen(req.user);
  const dish = await Dish.create({
    ...pick(req.body, EDITABLE),
    kitchen: kitchen._id,
    // The server stamps the time; the client only says "I checked them".
    allergensConfirmedAt: req.body?.confirmAllergens === true ? new Date() : null,
  });
  res.status(201).json(dish);
};

// GET /dishes/:id → with kitchen and portions from today for 8 days
export const getDish = async (req, res) => {
  const dish = await Dish.findById(objectId(req.params.id));
  if (!dish) fail("LOKMA_NOT_FOUND", 404);
  const kitchen = await Kitchen.findById(dish.kitchen);
  const isOwner = sameId(kitchen?.owner, req.user?._id) || req.user?.isAdmin;
  if (!isOwner && !dishIsPublic(dish, kitchen)) fail("LOKMA_NOT_FOUND", 404);
  const days = await DishDay.find({ dish: dish._id, day: { $gte: ilToday(), $lte: ilDay(7) } }).sort({ day: 1 });
  res.json({ dish, kitchen, days });
};

// PATCH /dishes/:id { ..., confirmAllergens?: true }
// Changing allergens or ingredients without a new confirmation hides the dish again.
export const updateDish = async (req, res) => {
  const { dish } = await loadDishForOwner(req.user, req.params.id);
  const changes = pick(req.body, EDITABLE);
  const safetyChanged =
    (changes.allergens !== undefined && !sameList(changes.allergens, dish.allergens)) ||
    (changes.ingredients !== undefined && String(changes.ingredients).trim() !== dish.ingredients);
  Object.assign(dish, changes);
  if (req.body?.confirmAllergens === true) dish.allergensConfirmedAt = new Date();
  else if (req.body?.confirmAllergens === false || safetyChanged) dish.allergensConfirmedAt = null;
  await dish.save();
  res.json(dish);
};

// DELETE /dishes/:id → deleted; a dish that was already ordered is only switched off,
// so past orders keep pointing at it.
export const deleteDish = async (req, res) => {
  const { dish } = await loadDishForOwner(req.user, req.params.id);
  if (await Order.exists({ "items.dish": dish._id })) {
    dish.isActive = false;
    await dish.save();
    return res.json({ deleted: false, deactivated: true, dish });
  }
  await DishDay.deleteMany({ dish: dish._id });
  await dish.deleteOne();
  res.json({ deleted: true });
};

// PUT /dishes/:id/days/:day { portionsTotal }
export const setPortions = async (req, res) => {
  const { dish, kitchen } = await loadDishForOwner(req.user, req.params.id);
  res.json(await setDishDay(dish, kitchen, req.params.day, req.body?.portionsTotal));
};
