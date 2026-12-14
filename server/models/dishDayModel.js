import mongoose from "mongoose";
import { cleanJson } from "./plugins.js";

// How many portions of a dish the cook makes on one day, and how many are left.
// Orders take portions with one atomic update per dish and day, so nothing is oversold.
const dishDaySchema = new mongoose.Schema({
  dish: { type: mongoose.Schema.Types.ObjectId, ref: "dishes", required: true },
  kitchen: { type: mongoose.Schema.Types.ObjectId, ref: "kitchens", required: true },
  day: { type: String, required: true, match: /^\d{4}-\d{2}-\d{2}$/ },
  portionsTotal: { type: Number, required: true, min: 0, max: 500 },
  portionsLeft: { type: Number, required: true, min: 0 },
});
dishDaySchema.index({ dish: 1, day: 1 }, { unique: true });
dishDaySchema.index({ day: 1 });
dishDaySchema.index({ kitchen: 1, day: 1 });
dishDaySchema.plugin(cleanJson);

const DishDay = mongoose.model("dish_days", dishDaySchema);
export default DishDay;
