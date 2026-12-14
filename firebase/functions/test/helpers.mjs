// Test helpers: talk to the local Firebase emulators (started by `npm test`).
import { initializeApp, getApps } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";

export const PROJECT = "demo-lokma";
export const REGION = "europe-west1";
const FN = `http://127.0.0.1:5001/${PROJECT}/${REGION}`;
const AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1";

if (!process.env.FIRESTORE_EMULATOR_HOST) process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
if (!process.env.FIREBASE_AUTH_EMULATOR_HOST) process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";
if (getApps().length === 0) initializeApp({ projectId: PROJECT });
export const db = getFirestore();

/** Calls a callable function. Returns { data } or { error: "LOKMA_..." }. */
export async function call(name, data = {}, token) {
  const res = await fetch(`${FN}/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify({ data }),
  });
  const body = await res.json();
  if (body.error) return { error: body.error.message, status: body.error.status };
  return { data: body.result };
}

/** Like call(), but throws on error. */
export async function ok(name, data, token) {
  const r = await call(name, data, token);
  if (r.error) throw new Error(`${name}: ${r.error}`);
  return r.data;
}

/** Signs in through the real email-code flow (test addresses have fixed codes). */
export async function login(email, code) {
  await ok("sendLoginCode", { email });
  const { token } = await ok("verifyLoginCode", { email, code });
  const res = await fetch(`${AUTH}/accounts:signInWithCustomToken?key=fake`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token, returnSecureToken: true }),
  });
  const j = await res.json();
  const uid = JSON.parse(Buffer.from(j.idToken.split(".")[1], "base64url").toString()).user_id;
  await db.doc(`profiles/${uid}`).set({ full_name: email.split("@")[0], locale: "ar", town: "الناصرة", avoid_allergens: [] }, { merge: true });
  return { token: j.idToken, uid };
}

export const ilDay = (offset = 0) =>
  new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Jerusalem" }).format(new Date(Date.now() + offset * 86400000));

export const key = () => crypto.randomUUID();

export async function clearFirestore() {
  await fetch(`http://127.0.0.1:8080/emulator/v1/projects/${PROJECT}/databases/(default)/documents`, { method: "DELETE" });
}
