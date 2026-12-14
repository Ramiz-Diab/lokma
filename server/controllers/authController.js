import User from "../models/userModel.js";
import { fail } from "../middleware/errors.js";
import { issueToken } from "../middleware/auth.js";
import { normalizeEmail, sendCode, verifyCode } from "../services/otp.js";

const adminEmails = () =>
  new Set(String(process.env.ADMIN_EMAILS ?? "").split(",").map((e) => e.trim().toLowerCase()).filter(Boolean));

// POST /auth/otp/send { email }
export const sendOtp = async (req, res) => {
  const email = normalizeEmail(req.body?.email);
  if (!email) fail("LOKMA_BAD_EMAIL", 400);
  const out = await sendCode(email);
  res.json({ sent: true, email, ...out });
};

// POST /auth/otp/verify { email, code } → { token, user, isNew }
export const verifyOtp = async (req, res) => {
  const email = normalizeEmail(req.body?.email);
  if (!email) fail("LOKMA_BAD_EMAIL", 400);
  await verifyCode(email, req.body?.code);

  let user = await User.findOne({ email });
  const isNew = !user;
  if (!user) user = await User.create({ email, isAdmin: adminEmails().has(email) });
  res.json({ token: issueToken(user), user, isNew });
};
