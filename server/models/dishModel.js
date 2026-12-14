import mongoose from "mongoose";
import { ALLERGENS, TAGS } from "./enums.js";
import { cleanJson } from "./plugins.js";

const dishSchema = new mongoose.Schema(
  {
    kitchen: { type: mongoose.Schema.Types.ObjectId, ref: "kitchens", required: true, index: true },
    name: { type: String, required: [true, "dish name is required"], trim: true, minlength: 2, maxlength: 80 },
    description: { type: String, default: "", trim: true, maxlength: 1000 },
    ingredients: { type: String, default: "", trim: true, maxlength: 500 },
    priceAgorot: {
      type: Number,
      required: [true, "price is required"],
      min: [100, "price is at least 1 NIS"],
      max: [100000, "price is at most 1000 NIS"],
      validate: { validator: Number.isInteger, message: "price is in whole agorot" },
    },
    tags: { type: [{ type: String, enum: TAGS }], default: [] },
    allergens: { type: [{ type: String, enum: ALLERGENS }], default: [] },
    // Set by the server when the cook confirms the allergens. Cleared when allergens or
    // ingredients change without a new confirmation: then the dish is hidden again.
    allergensConfirmedAt: { type: Date, default: null },
    photoPath: { type: String, default: null },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true },
);
dishSchema.plugin(cleanJson);

const Dish = mongoose.model("dishes", dishSchema);
export default Dish;
