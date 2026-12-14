// The public menu of a day: dishes that are active, allergen-confirmed, from approved
// kitchens, with portions planned for that day.
import Kitchen from "../models/kitchenModel.js";
import Dish from "../models/dishModel.js";
import DishDay from "../models/dishDayModel.js";

const PUBLIC_KITCHEN_FIELDS = "name bio town approxLat approxLng delivers deliveryFeeAgorot status ratingAvg ratingCount photoPath";

/** [{ dish, kitchen, day }] for one day; optionally only one kitchen. */
export async function publicMenu(day, { kitchenId } = {}) {
  const days = await DishDay.find({ day, ...(kitchenId && { kitchen: kitchenId }) });
  if (days.length === 0) return [];
  const dishes = await Dish.find({
    _id: { $in: days.map((d) => d.dish) },
    isActive: true,
    allergensConfirmedAt: { $ne: null },
  });
  const kitchens = await Kitchen.find(
    { _id: { $in: [...new Set(dishes.map((d) => String(d.kitchen)))] }, status: "approved" },
    PUBLIC_KITCHEN_FIELDS,
  );
  const kitchenById = new Map(kitchens.map((k) => [String(k._id), k]));
  const dayByDish = new Map(days.map((d) => [String(d.dish), d]));
  return dishes
    .filter((d) => kitchenById.has(String(d.kitchen)))
    .map((d) => ({ dish: d, kitchen: kitchenById.get(String(d.kitchen)), day: dayByDish.get(String(d._id)) }));
}

/** Plain rows for the AI rules (rankMenu / recommend). */
export function menuRows(menu) {
  return menu.map(({ dish, kitchen, day }) => ({
    dish_id: String(dish._id),
    kitchen_id: String(kitchen._id),
    name: dish.name,
    description: dish.description ?? "",
    ingredients: dish.ingredients ?? "",
    price_agorot: dish.priceAgorot,
    tags: dish.tags ?? [],
    allergens: dish.allergens ?? [],
    portions_left: day.portionsLeft,
    kitchen_rating: Number(kitchen.ratingAvg ?? 0),
  }));
}

export const menuItemJson = ({ dish, kitchen, day }) => ({
  dish,
  kitchen,
  day: { day: day.day, portionsTotal: day.portionsTotal, portionsLeft: day.portionsLeft },
});
