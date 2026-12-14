// Sign-in by phone: a 6-digit code by SMS, valid 10 minutes, 5 tries, one send per minute.
import crypto from "node:crypto";
import OtpCode from "../models/otpCodeModel.js";
import { fail } from "../middleware/errors.js";

export const CODE_TTL_MS = 10 * 60 * 1000;
export const RESEND_AFTER_MS = 60 * 1000;
export const MAX_ATTEMPTS = 5;

/** "050-1234567", "+972 50 123 4567", "0501234567" → "972501234567"; null when it is not an Israeli mobile. */
export function normalizePhone(input) {
  let d = String(input ?? "").replace(/[\s\-().]/g, "");
  if (d.startsWith("+")) d = d.slice(1);
  if (d.startsWith("00")) d = d.slice(2);
  if (d.startsWith("0")) d = `972${d.slice(1)}`;
  return /^9725\d{8}$/.test(d) ? d : null;
}

function testCodes() {
  if (process.env.NODE_ENV === "production") return new Map();
  return new Map(
    String(process.env.OTP_TEST_CODES ?? "")
      .split(",")
      .map((p) => p.trim().split(":"))
      .filter(([phone, code]) => phone && /^\d{6}$/.test(code ?? "")),
  );
}

const hash = (phone, code) =>
  crypto.createHmac("sha256", process.env.JWT_SECRET ?? "").update(`${phone}:${code}`).digest("hex");

async function sendSms(phone, text) {
  const provider = process.env.SMS_PROVIDER ?? "console";
  if (provider === "console") {
    console.log(`[sms to +${phone}] ${text}`);
    return;
  }
  // A real provider (e.g. Twilio or an Israeli SMS gateway) is wired here before launch.
  throw new Error(`SMS provider "${provider}" is not set up`);
}

export async function sendCode(phone) {
  const now = Date.now();
  const existing = await OtpCode.findOne({ phone });
  if (existing && now - existing.sentAt.getTime() < RESEND_AFTER_MS) {
    const retryIn = Math.ceil((RESEND_AFTER_MS - (now - existing.sentAt.getTime())) / 1000);
    fail("LOKMA_OTP_TOO_SOON", 429, { retryIn });
  }
  const fixed = testCodes().get(phone);
  const code = fixed ?? String(crypto.randomInt(0, 1_000_000)).padStart(6, "0");
  await OtpCode.findOneAndUpdate(
    { phone },
    { codeHash: hash(phone, code), attempts: 0, sentAt: new Date(now), expiresAt: new Date(now + CODE_TTL_MS) },
    { upsert: true },
  );
  if (!fixed) await sendSms(phone, `لُقمة: كود الدخول ${code}`);
  return { resendIn: RESEND_AFTER_MS / 1000 };
}

/** Checks a code. Throws LOKMA_OTP_EXPIRED / LOKMA_OTP_LOCKED / LOKMA_OTP_WRONG (with attemptsLeft). */
export async function verifyCode(phone, code) {
  const doc = await OtpCode.findOne({ phone });
  if (!doc || doc.expiresAt.getTime() < Date.now()) fail("LOKMA_OTP_EXPIRED", 400);
  if (doc.attempts >= MAX_ATTEMPTS) fail("LOKMA_OTP_LOCKED", 429);

  const expected = Buffer.from(doc.codeHash, "hex");
  const given = Buffer.from(hash(phone, String(code ?? "")), "hex");
  if (!crypto.timingSafeEqual(expected, given)) {
    const updated = await OtpCode.findOneAndUpdate(
      { _id: doc._id },
      { $inc: { attempts: 1 } },
      { returnDocument: "after" },
    );
    const attemptsLeft = Math.max(0, MAX_ATTEMPTS - (updated?.attempts ?? MAX_ATTEMPTS));
    if (attemptsLeft === 0) fail("LOKMA_OTP_LOCKED", 429);
    fail("LOKMA_OTP_WRONG", 400, { attemptsLeft });
  }
  await OtpCode.deleteOne({ _id: doc._id });
}
