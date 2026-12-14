import User from "../models/userModel.js";
import { fail } from "../middleware/errors.js";
import { issueToken } from "../middleware/auth.js";
import { normalizePhone, sendCode, verifyCode } from "../services/otp.js";

const adminPhones = () =>
  new Set(String(process.env.ADMIN_PHONES ?? "").split(",").map((p) => p.trim()).filter(Boolean));

// POST /auth/otp/send { phone }
export const sendOtp = async (req, res) => {
  const phone = normalizePhone(req.body?.phone);
  if (!phone) fail("LOKMA_BAD_PHONE", 400);
  const out = await sendCode(phone);
  res.json({ sent: true, phone, ...out });
};

// POST /auth/otp/verify { phone, code } → { token, user, isNew }
export const verifyOtp = async (req, res) => {
  const phone = normalizePhone(req.body?.phone);
  if (!phone) fail("LOKMA_BAD_PHONE", 400);
  await verifyCode(phone, req.body?.code);

  let user = await User.findOne({ phone });
  const isNew = !user;
  if (!user) user = await User.create({ phone, isAdmin: adminPhones().has(phone) });
  res.json({ token: issueToken(user), user, isNew });
};
