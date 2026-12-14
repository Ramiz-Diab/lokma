// Runs the callable functions outside Google Cloud, on any Node HTTP host (Vercel, free plan).
//
// Why: Cloud Functions need Firebase's paid Blaze plan. The free Spark plan still gives us
// Firestore, Auth and Hosting, so the same function code runs on Vercel and talks to Firestore
// through the Admin SDK (credentials in FIREBASE_SERVICE_ACCOUNT, see common.ts).
//
// The endpoint speaks Firebase's callable protocol, so the app keeps using the Firebase
// Functions SDK (httpsCallableFromUrl) and gets the same FirebaseFunctionsException errors:
//   POST /api/<name>   body {"data": ...}   Authorization: Bearer <Firebase ID token>
//   200 {"result": ...}  |  4xx/5xx {"error": {"status", "message", "details"}}

import { timingSafeEqual } from "node:crypto";
import type { IncomingMessage, ServerResponse } from "node:http";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { auth } from "./common.js";
import * as functions from "./index.js";
import { expireStale } from "./orders.js";

type Runnable = { run: (req: CallableRequest) => unknown; __endpoint?: { callableTrigger?: unknown } };

/** Only callable functions are reachable (not the scheduled one). */
const CALLABLES = new Map<string, Runnable>(
  Object.entries(functions as unknown as Record<string, Runnable>).filter(([, f]) => f.__endpoint?.callableTrigger !== undefined),
);

export const callableNames = () => [...CALLABLES.keys()];

const MAX_BODY = 1_000_000;

function send(res: ServerResponse, status: number, body: unknown) {
  res.statusCode = status;
  res.setHeader("Content-Type", "application/json; charset=utf-8");
  res.end(JSON.stringify(body));
}

/** ALLOWED_ORIGINS = comma-separated web origins; unset allows any (requests carry a bearer token, no cookies). */
function cors(req: IncomingMessage, res: ServerResponse) {
  const allowed = (process.env.ALLOWED_ORIGINS ?? "").split(",").map((s) => s.trim()).filter(Boolean);
  const origin = req.headers.origin;
  if (allowed.length === 0) res.setHeader("Access-Control-Allow-Origin", "*");
  else if (origin && allowed.includes(origin)) {
    res.setHeader("Access-Control-Allow-Origin", origin);
    res.setHeader("Vary", "Origin");
  }
  res.setHeader("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.setHeader("Access-Control-Allow-Headers", req.headers["access-control-request-headers"] ?? "Content-Type, Authorization");
  res.setHeader("Access-Control-Max-Age", "3600");
}

async function readJson(req: IncomingMessage): Promise<unknown> {
  // Vercel parses the body itself; a plain Node server leaves the stream to us.
  const pre = (req as IncomingMessage & { body?: unknown }).body;
  if (pre !== undefined) {
    if (typeof pre === "string") return JSON.parse(pre);
    if (Buffer.isBuffer(pre)) return JSON.parse(pre.toString("utf8"));
    return pre;
  }
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const c of req) {
    size += (c as Buffer).length;
    if (size > MAX_BODY) throw new HttpsError("invalid-argument", "Request too large");
    chunks.push(c as Buffer);
  }
  return chunks.length ? JSON.parse(Buffer.concat(chunks).toString("utf8")) : {};
}

async function authOf(req: IncomingMessage): Promise<CallableRequest["auth"]> {
  const h = req.headers.authorization;
  const m = typeof h === "string" ? /^Bearer\s+(.+)$/i.exec(h) : null;
  if (!m) return undefined;
  try {
    const token = await auth.verifyIdToken(m[1]);
    return { uid: token.uid, token, rawToken: m[1] };
  } catch {
    throw new HttpsError("unauthenticated", "Unauthenticated");
  }
}

/** POST /api/<name>: runs the callable function <name>. */
export async function callableHandler(req: IncomingMessage, res: ServerResponse) {
  cors(req, res);
  if (req.method === "OPTIONS") {
    res.statusCode = 204;
    res.end();
    return;
  }
  const name = new URL(req.url ?? "/", "http://local").pathname.split("/").filter(Boolean).pop() ?? "";
  const fn = CALLABLES.get(name);
  if (!fn) return send(res, 404, { error: { status: "NOT_FOUND", message: "NOT_FOUND" } });
  if (req.method !== "POST") return send(res, 405, { error: { status: "INVALID_ARGUMENT", message: "POST only" } });
  try {
    let body: unknown;
    try {
      body = await readJson(req);
    } catch (e) {
      if (e instanceof HttpsError) throw e;
      throw new HttpsError("invalid-argument", "Bad JSON");
    }
    if (!body || typeof body !== "object" || !("data" in body)) throw new HttpsError("invalid-argument", "Bad Request");
    const request = {
      data: (body as { data: unknown }).data,
      auth: await authOf(req),
      rawRequest: req,
      acceptsStreaming: false,
    } as unknown as CallableRequest;
    const result = await fn.run(request);
    send(res, 200, { result: result ?? null });
  } catch (e) {
    if (e instanceof HttpsError) return send(res, e.httpErrorCode.status, { error: e.toJSON() });
    console.error(name, e);
    send(res, 500, { error: { status: "INTERNAL", message: "INTERNAL" } });
  }
}

/** GET /api/cron/expire: cancels unanswered orders from past days. Vercel Cron sends CRON_SECRET. */
export async function cronHandler(req: IncomingMessage, res: ServerResponse) {
  const secret = process.env.CRON_SECRET ?? "";
  const given = Buffer.from(String(req.headers.authorization ?? ""));
  const want = Buffer.from(`Bearer ${secret}`);
  if (!secret || given.length !== want.length || !timingSafeEqual(given, want)) {
    return send(res, 401, { error: "unauthorized" });
  }
  const expired = await expireStale();
  send(res, 200, { expired });
}
