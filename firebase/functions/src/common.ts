// Shared helpers for every Lokma Cloud Function.
//
// Security model (replaces Postgres Row Level Security):
//   * Clients read Firestore directly; firestore.rules decides what each user may see.
//   * Every write that has a business rule (orders, portions, dishes, kitchens, reviews,
//     reports, admin actions) goes through a callable function here, using the Admin SDK.
//     The rules deny those writes from clients, so the invariants cannot be bypassed.
//   * Errors are thrown as `LOKMA_<CODE>[:detail...]`, the same codes the app already translates.

import { initializeApp, getApps, cert } from "firebase-admin/app";
import { getFirestore, Timestamp, type DocumentSnapshot, type Transaction } from "firebase-admin/firestore";
import { getAuth } from "firebase-admin/auth";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { setGlobalOptions } from "firebase-functions/v2";

// On Google's servers (or the emulators) the Admin SDK finds its own credentials. Elsewhere
// (Vercel, see http.ts) it reads the service-account key from FIREBASE_SERVICE_ACCOUNT.
const serviceAccount = process.env.FIREBASE_SERVICE_ACCOUNT;
if (getApps().length === 0) {
  initializeApp(serviceAccount ? { credential: cert(JSON.parse(serviceAccount)) } : undefined);
}

/** Close to Israel and offers every service we use. Keep in step with the app (Env.functionsRegion). */
export const REGION = "europe-west1";
setGlobalOptions({ region: REGION, maxInstances: 10 });

export const db = getFirestore();
export const auth = getAuth();
export { Timestamp };

export const isEmulator = process.env.FUNCTIONS_EMULATOR === "true";

// ------------------------------------------------------------------ enums (same values as before)
export const KITCHEN_STATUSES = ["pending", "approved", "suspended"] as const;
export const ORDER_STATUSES = ["sent", "accepted", "rejected", "ready", "picked_up", "cancelled"] as const;
export type OrderStatus = typeof ORDER_STATUSES[number];
export const REPORT_REASONS = ["food_quality", "allergy", "no_show", "late", "behaviour", "hygiene", "other"] as const;

// ------------------------------------------------------------------ errors
const CODE_TYPE: Record<string, "unauthenticated" | "permission-denied" | "not-found"> = {
  AUTH_REQUIRED: "unauthenticated",
  FORBIDDEN: "permission-denied",
  NOT_FOUND: "not-found",
};

/** Throws `LOKMA_<code>:<detail>...`, e.g. fail("SOLD_OUT", dishId, 0). */
export function fail(code: string, ...details: (string | number)[]): never {
  const msg = `LOKMA_${code}${details.map((d) => `:${d}`).join("")}`;
  throw new HttpsError(CODE_TYPE[code] ?? "failed-precondition", msg);
}

export function requireAuth(req: CallableRequest): string {
  const uid = req.auth?.uid;
  if (!uid) fail("AUTH_REQUIRED");
  return uid;
}

export async function isAdmin(uid: string | undefined, tx?: Transaction): Promise<boolean> {
  if (!uid) return false;
  const ref = db.doc(`profiles/${uid}`);
  const snap = tx ? await tx.get(ref) : await ref.get();
  return snap.get("is_admin") === true;
}

export async function requireAdmin(req: CallableRequest): Promise<string> {
  const uid = requireAuth(req);
  if (!(await isAdmin(uid))) fail("FORBIDDEN");
  return uid;
}

// ------------------------------------------------------------------ input checks
export function str(v: unknown, { min = 0, max, trim = true }: { min?: number; max: number; trim?: boolean }): string {
  if (v === undefined || v === null) v = "";
  if (typeof v !== "string") fail("BAD_INPUT");
  const s = trim ? v.trim() : v;
  if (s.length < min || s.length > max) fail("BAD_INPUT");
  return s;
}

export function int(v: unknown, min: number, max: number, code = "BAD_INPUT"): number {
  if (typeof v !== "number" || !Number.isInteger(v) || v < min || v > max) fail(code);
  return v;
}

export function oneOf<T extends string>(v: unknown, values: readonly T[], code = "BAD_INPUT"): T {
  if (typeof v !== "string" || !(values as readonly string[]).includes(v)) fail(code);
  return v as T;
}

export function id(v: unknown): string {
  if (typeof v !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(v)) fail("BAD_INPUT");
  return v;
}

// ------------------------------------------------------------------ days in Israel time
const DAY_RE = /^\d{4}-\d{2}-\d{2}$/;

/** Today's date in Israel, YYYY-MM-DD (what Postgres il_today() was). */
export function ilToday(now = new Date()): string {
  return new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Jerusalem" }).format(now);
}

export function addDays(day: string, n: number): string {
  const d = new Date(`${day}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}

/** ISO weekday, 1 = Monday .. 7 = Sunday. */
export function isoWeekday(day: string): number {
  const wd = new Date(`${day}T00:00:00Z`).getUTCDay();
  return wd === 0 ? 7 : wd;
}

export function dayArg(v: unknown, code = "BAD_DAY"): string {
  if (typeof v !== "string" || !DAY_RE.test(v) || Number.isNaN(Date.parse(`${v}T00:00:00Z`))) fail(code);
  return v;
}

/** A day the cook/customer may use: today .. today + 7 (Israel time). */
export function orderableDay(v: unknown): string {
  const day = dayArg(v);
  const today = ilToday();
  if (day < today || day > addDays(today, 7)) fail("BAD_DAY");
  return day;
}

// ------------------------------------------------------------------ output
/** Firestore data → plain JSON for the app: Timestamps become ISO strings, the doc id is `id`. */
export function plain(snap: DocumentSnapshot, idField = "id"): Record<string, unknown> {
  return { [idField]: snap.id, ...toJson(snap.data() ?? {}) };
}

export function toJson(v: unknown): any {
  if (v instanceof Timestamp) return v.toDate().toISOString();
  if (Array.isArray(v)) return v.map(toJson);
  if (v && typeof v === "object") {
    return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, toJson(x)]));
  }
  return v;
}

// ------------------------------------------------------------------ dishes: who sees them
export interface DayPortions {
  total: number;
  left: number;
}
export type DaysMap = Record<string, DayPortions>;

/** Days with portions on offer: what the menu query matches with array-contains. */
export function openDays(days: DaysMap): string[] {
  return Object.keys(days).filter((d) => (days[d]?.total ?? 0) > 0).sort();
}

/** A dish is on the public menu when active, allergen-confirmed and its kitchen is approved. */
export function isPublicDish(d: { is_active?: unknown; allergens_confirmed_at?: unknown; kitchen_approved?: unknown }) {
  return d.is_active === true && d.allergens_confirmed_at != null && d.kitchen_approved === true;
}

/** Keeps the dish's portions history to 100 days (enough for the 28-day forecast). */
export function pruneDays(days: DaysMap, today = ilToday()): DaysMap {
  const oldest = addDays(today, -100);
  return Object.fromEntries(Object.entries(days).filter(([d]) => d >= oldest));
}
