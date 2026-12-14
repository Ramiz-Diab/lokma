import mongoose from "mongoose";
import { ALLERGENS, LOCALES } from "./enums.js";
import { cleanJson } from "./plugins.js";

const userSchema = new mongoose.Schema(
  {
    // International form without "+", e.g. 972501234567. Unique: one account per phone.
    phone: { type: String, required: true, unique: true, match: [/^972\d{8,9}$/, "invalid phone"] },
    fullName: { type: String, default: "", trim: true, maxlength: [80, "name is at most 80 characters"] },
    locale: { type: String, enum: LOCALES, default: "ar" },
    town: { type: String, trim: true, maxlength: 60, default: null },
    isAdmin: { type: Boolean, default: false },
    // "What AI avoids for me": private to the user, never shown to cooks.
    avoidAllergens: { type: [{ type: String, enum: ALLERGENS }], default: [] },
  },
  { timestamps: true },
);
userSchema.plugin(cleanJson);

const User = mongoose.model("users", userSchema);
export default User;
