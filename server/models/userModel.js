import mongoose from "mongoose";
import { ALLERGENS, LOCALES } from "./enums.js";
import { cleanJson } from "./plugins.js";

const userSchema = new mongoose.Schema(
  {
    // Lower-case email address. Unique: one account per email. (No phone numbers are kept.)
    email: { type: String, required: true, unique: true, lowercase: true, trim: true, maxlength: 254 },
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
