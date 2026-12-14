import mongoose from "mongoose";

// One pending sign-in code per email address. Only a hash of the code is stored.
// MongoDB removes the document by itself once it expires (TTL index).
const otpCodeSchema = new mongoose.Schema({
  email: { type: String, required: true, unique: true },
  codeHash: { type: String, required: true },
  attempts: { type: Number, default: 0 },
  sentAt: { type: Date, default: Date.now },
  expiresAt: { type: Date, required: true },
});
otpCodeSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });

const OtpCode = mongoose.model("otp_codes", otpCodeSchema);
export default OtpCode;
