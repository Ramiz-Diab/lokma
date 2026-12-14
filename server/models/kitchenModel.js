import mongoose from "mongoose";
import { KITCHEN_STATUSES } from "./enums.js";
import { cleanJson } from "./plugins.js";

const kitchenSchema = new mongoose.Schema(
  {
    // Null after the owner deletes their account; the kitchen is then suspended.
    owner: { type: mongoose.Schema.Types.ObjectId, ref: "users", default: null },
    name: { type: String, required: [true, "kitchen name is required"], trim: true, minlength: 2, maxlength: 60 },
    bio: { type: String, default: "", trim: true, maxlength: 500 },
    town: { type: String, required: [true, "town is required"], trim: true, minlength: 2, maxlength: 60 },
    // Approximate location only (about 100 m), for distance sorting.
    approxLat: { type: Number, min: 29, max: 34, default: null },
    approxLng: { type: Number, min: 34, max: 36, default: null },
    delivers: { type: Boolean, default: false },
    deliveryFeeAgorot: { type: Number, default: 0, min: 0, max: 10000, validate: Number.isInteger },
    status: { type: String, enum: KITCHEN_STATUSES, default: "pending" },
    ratingAvg: { type: Number, default: 0 },
    ratingCount: { type: Number, default: 0 },
    photoPath: { type: String, default: null },
    // Exact address: never sent with the kitchen. Customers get it through the order
    // only once their order is accepted (GET /orders/:id/pickup-address).
    privateInfo: {
      type: {
        address: { type: String, trim: true, minlength: 3, maxlength: 300 },
        pickupNotes: { type: String, trim: true, maxlength: 300, default: "" },
      },
      select: false,
      default: undefined,
    },
  },
  { timestamps: true },
);
// One kitchen per owner (ownerless kitchens are not counted).
kitchenSchema.index({ owner: 1 }, { unique: true, partialFilterExpression: { owner: { $type: "objectId" } } });
kitchenSchema.index({ status: 1, town: 1 });
kitchenSchema.plugin(cleanJson);

const Kitchen = mongoose.model("kitchens", kitchenSchema);
export default Kitchen;
