// Sign-in with a 6-digit code sent by email (free; no SMS, no phone numbers).
// Firebase Auth has no email-code sign-in of its own, so:
//   1. sendLoginCode   stores a hash of a random code and emails the code (Brevo API).
//   2. verifyLoginCode checks it (10 minutes, 5 tries) and returns a Firebase custom token;
//      the app signs in with it. The Firebase user is created on first sign-in.
// Google sign-in is Firebase Auth's own provider and needs nothing here.
//
// Local emulator: no email is sent; the code is printed in the functions log, and the
// test addresses below always use their fixed code. Neither works in production.

import { createHash, randomInt } from "node:crypto";
import { onCall } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { db, auth, fail, isEmulator, Timestamp } from "./common.js";

// Brevo (free: 300 emails a day, no own domain needed). The sender address must be one you
// verified in Brevo (Senders), e.g. your Gmail; LOGIN_EMAIL_FROM holds it.
const BREVO_API_KEY = defineSecret("BREVO_API_KEY"); // binds the secret when deployed to Firebase
const sender = () => ({ name: process.env.LOGIN_EMAIL_NAME || "لُقمة Lokma", email: process.env.LOGIN_EMAIL_FROM ?? "" });

/** The Brevo "send transactional email" request for one login code. */
export function brevoRequest(to: string, code: string, key: string) {
  return {
    url: "https://api.brevo.com/v3/smtp/email",
    init: {
      method: "POST",
      headers: { "api-key": key, "Content-Type": "application/json", Accept: "application/json" },
      body: JSON.stringify({ sender: sender(), to: [{ email: to }], subject: BODY.subject, htmlContent: BODY.html(code) }),
    },
  };
}

/** Local-only test accounts (emulator): fixed codes, no email. */
export const TEST_CODES: Record<string, string> = {
  "cook@lokma.test": "101101",
  "cook2@lokma.test": "102102",
  "cook3@lokma.test": "103103",
  "shopper@lokma.test": "222222",
  "shopper2@lokma.test": "333333",
  "admin@lokma.test": "999999",
};

const TTL_MS = 10 * 60 * 1000;
const MAX_TRIES = 5;
const RESEND_GAP_MS = 30 * 1000;
const MAX_PER_HOUR = 5;
const EMAIL_RE = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,}$/;

const hash = (s: string) => createHash("sha256").update(s).digest("hex");

function email(v: unknown): string {
  if (typeof v !== "string") fail("BAD_EMAIL");
  const e = v.trim().toLowerCase();
  if (e.length > 254 || !EMAIL_RE.test(e)) fail("BAD_EMAIL");
  return e;
}

const BODY = {
  subject: "رمز الدخول إلى لُقمة · קוד כניסה ללוקמה · Lokma sign-in code",
  html: (code: string) => `<div dir="rtl" style="font-family:sans-serif;font-size:16px">
<p>رمز الدخول إلى لُقمة:</p>
<p style="font-size:32px;letter-spacing:8px;font-weight:bold">${code}</p>
<p>الرمز صالح 10 دقائق. إذا ما طلبته، تجاهل هالرسالة.</p>
<p dir="ltr">Your Lokma code. It expires in 10 minutes.</p></div>`,
};

async function sendEmail(to: string, code: string) {
  // The secret is also exposed as an environment variable, which is all Vercel has.
  const key = process.env.BREVO_API_KEY;
  if (!key) {
    if (isEmulator) {
      console.log(`[login code] ${to}: ${code}`);
      return;
    }
    console.error("BREVO_API_KEY is not set");
    fail("EMAIL_NOT_SENT");
  }
  if (!process.env.LOGIN_EMAIL_FROM) {
    console.error("LOGIN_EMAIL_FROM is not set (a sender verified in Brevo)");
    fail("EMAIL_NOT_SENT");
  }
  const { url, init } = brevoRequest(to, code, key);
  const res = await fetch(url, init);
  if (!res.ok) {
    console.error("brevo failed", res.status, (await res.text()).slice(0, 300));
    fail("EMAIL_NOT_SENT");
  }
}

export const sendLoginCode = onCall({ secrets: [BREVO_API_KEY] }, async (req) => {
  const to = email(req.data?.email);
  const ref = db.doc(`login_codes/${hash(to)}`);
  const now = Date.now();
  const fixed = isEmulator ? TEST_CODES[to] : undefined;
  const code = fixed ?? String(randomInt(0, 1_000_000)).padStart(6, "0");

  await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    const sends: number[] = ((cur.get("sends") as number[] | undefined) ?? []).filter((t) => now - t < 3600_000);
    if (!fixed) {
      if (sends.length && now - sends[sends.length - 1] < RESEND_GAP_MS) fail("TOO_SOON");
      if (sends.length >= MAX_PER_HOUR) fail("TOO_MANY");
    }
    tx.set(ref, {
      code_hash: hash(`${to}:${code}`),
      expires_at: Timestamp.fromMillis(now + TTL_MS),
      tries: 0,
      sends: [...sends, now],
    });
  });
  if (!fixed) await sendEmail(to, code);
  return { ok: true };
});

export const verifyLoginCode = onCall(async (req) => {
  const to = email(req.data?.email);
  const code = typeof req.data?.code === "string" ? req.data.code.trim() : "";
  if (!/^\d{6}$/.test(code)) fail("CODE_WRONG", MAX_TRIES);
  const ref = db.doc(`login_codes/${hash(to)}`);

  const result = await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    if (!cur.exists) return "expired" as const;
    if ((cur.get("expires_at") as Timestamp).toMillis() < Date.now()) return "expired" as const;
    const tries = (cur.get("tries") as number) ?? 0;
    if (tries >= MAX_TRIES) return "locked" as const;
    if (cur.get("code_hash") !== hash(`${to}:${code}`)) {
      tx.update(ref, { tries: tries + 1 });
      return MAX_TRIES - tries - 1;
    }
    tx.update(ref, { expires_at: Timestamp.fromMillis(0), tries: MAX_TRIES, code_hash: "" });
    return "ok" as const;
  });
  if (result === "expired") fail("CODE_EXPIRED");
  if (result === "locked") fail("CODE_LOCKED");
  if (typeof result === "number") result > 0 ? fail("CODE_WRONG", result) : fail("CODE_LOCKED");

  let uid: string;
  try {
    uid = (await auth.getUserByEmail(to)).uid;
  } catch (e) {
    if ((e as { code?: string }).code !== "auth/user-not-found") throw e;
    uid = (await auth.createUser({ email: to, emailVerified: true })).uid;
  }
  return { token: await auth.createCustomToken(uid) };
});
