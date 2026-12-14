import { isDay, ilToday } from "../services/dates.js";
import { menuItemJson, publicMenu } from "../services/menu.js";

// GET /menu?day=YYYY-MM-DD → [{ dish, kitchen, day: { portionsTotal, portionsLeft } }]
export const getMenu = async (req, res) => {
  const day = isDay(req.query.day) ? req.query.day : ilToday();
  const menu = await publicMenu(day);
  res.json({ day, items: menu.map(menuItemJson) });
};
