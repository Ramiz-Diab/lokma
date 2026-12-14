// Sign-in by email: a 6-digit code, valid 10 minutes, 5 tries, one send per minute.
// No phone numbers and no SMS.
import crypto from "node:crypto";
import OtpCode from "../models/otpCodeModel.js";
import { fail } from "../middleware/errors.js";

export const CODE_TTL_MS = 10 * 60 * 1000;
export const RESEND_AFTER_MS = 60 * 1000;
export const MAX_ATTEMPTS = 5;

/** " Sami@Gmail.com " → "sami@gmail.com"; null when it does not look like an email address. */
export function normalizeEmail(input) {
  const e = String(input ?? "").trim().toLowerCase();
  return e.length <= 254 && /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,}$/.test(e) ? e : null;
}

function testCodes() {
  if (process.env.NODE_ENV === "production") return new Map();
  return new Map(
    String(process.env.OTP_TEST_CODES ?? "")
      .split(",")
      .map((p) => p.trim().split(":"))
      .filter(([email, code]) => email && /^\d{6}$/.test(code ?? ""))
      .map(([email, code]) => [email.toLowerCase(), code]),
  );
}

const hash = (email, code) =>
  crypto.createHmac("sha256", process.env.JWT_SECRET ?? "").update(`${email}:${code}`).digest("hex");

async function sendEmail(email, code) {
  const provider = process.env.EMAIL_PROVIDER ?? "console";
  if (provider === "console") {
    console.log(`[email to ${email}] Lokma code: ${code}`);
    return;
  }
  if (provider === "resend") {
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${process.env.RESEND_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        from: process.env.LOGIN_EMAIL_FROM || "Lokma <onboarding@resend.dev>",
        to: [email],
        subject: "رمز الدخول إلى لُقمة · Lokma sign-in code",
        html: `<p dir="rtl">رمز الدخول إلى لُقمة: <b style="font-size:24px">${code}</b> (صالح 10 دقائق)</p>`,
      }),
    });
    if (!res.ok) throw new Error(`email failed: ${res.status}`);
    return;
  }
  throw new Error(`Email provider "${provider}" is not set up`);
}

export async function sendCode(email) {
  const now = Date.now();
  const existing = await OtpCode.findOne({ email });
  if (existing && now - existing.sentAt.getTime() < RESEND_AFTER_MS) {
    const retryIn = Math.ceil((RESEND_AFTER_MS - (now - existing.sentAt.getTime())) / 1000);
    fail("LOKMA_OTP_TOO_SOON", 429, { retryIn });
  }
  const fixed = testCodes().get(email);
  const code = fixed ?? String(crypto.randomInt(0, 1_000_000)).padStart(6, "0");
  await OtpCode.findOneAndUpdate(
    { email },
    { codeHash: hash(email, code), attempts: 0, sentAt: new Date(now), expiresAt: new Date(now + CODE_TTL_MS) },
    { upsert: true },
  );
  if (!fixed) await sendEmail(email, code);
  return { resendIn: RESEND_AFTER_MS / 1000 };
}

/** Checks a code. Throws LOKMA_OTP_EXPIRED / LOKMA_OTP_LOCKED / LOKMA_OTP_WRONG (with attemptsLeft). */
export async function verifyCode(email, code) {
  const doc = await OtpCode.findOne({ email });
  if (!doc || doc.expiresAt.getTime() < Date.now()) fail("LOKMA_OTP_EXPIRED", 400);
  if (doc.attempts >= MAX_ATTEMPTS) fail("LOKMA_OTP_LOCKED", 429);

  const expected = Buffer.from(doc.codeHash, "hex");
  const given = Buffer.from(hash(email, String(code ?? "")), "hex");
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
