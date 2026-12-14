// The Vercel adapter (src/http.ts): the same callable functions over plain HTTP,
// with Firebase ID-token checks, CORS, error mapping, the daily cron and photo tickets.
import { test, before, after } from "node:test";
import assert from "node:assert/strict";
import { createServer } from "node:http";
import { createHash } from "node:crypto";
import { createRequire } from "node:module";
import { login, db, clearFirestore } from "./helpers.mjs";

const require = createRequire(import.meta.url);
const { callableHandler, cronHandler } = require("../lib/http.js");
const { signParams } = require("../lib/photos.js");

let server, base, cook;

before(async () => {
  await clearFirestore();
  cook = await login("cook3@lokma.test", "103103");
  server = createServer((req, res) => (req.url.startsWith("/api/cron/") ? cronHandler : callableHandler)(req, res));
  await new Promise((r) => server.listen(0, "127.0.0.1", r));
  base = `http://127.0.0.1:${server.address().port}`;
});

after(() => new Promise((r) => server.close(r)));

async function post(name, data, token, extra = {}) {
  const res = await fetch(`${base}/api/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}), ...extra },
    body: JSON.stringify({ data }),
  });
  return { status: res.status, body: await res.json(), headers: res.headers };
}

test("runs a callable with the caller's ID token", async () => {
  const r = await post("saveKitchen", {
    name: "مطبخ فيرسل", bio: "", town: "الناصرة", delivers: false, delivery_fee_agorot: 0,
    address: "شارع 2، الناصرة", pickup_notes: "",
  }, cook.token);
  assert.equal(r.status, 200, JSON.stringify(r.body));
  const k = await db.doc(`kitchens/${cook.uid}`).get();
  assert.equal(k.get("owner_id"), cook.uid);
  assert.equal(r.headers.get("access-control-allow-origin"), "*");
});

test("errors keep the callable format and LOKMA codes", async () => {
  const noAuth = await post("saveKitchen", { name: "x" });
  assert.equal(noAuth.status, 401);
  assert.equal(noAuth.body.error.status, "UNAUTHENTICATED");
  assert.equal(noAuth.body.error.message, "LOKMA_AUTH_REQUIRED");

  const notAdmin = await post("adminOverview", {}, cook.token);
  assert.equal(notAdmin.status, 403);
  assert.match(notAdmin.body.error.message, /^LOKMA_FORBIDDEN/);

  const badToken = await post("saveKitchen", {}, "not-a-token");
  assert.equal(badToken.status, 401);
  assert.equal(badToken.body.error.status, "UNAUTHENTICATED");
});

test("only callable functions are reachable", async () => {
  assert.equal((await post("expireStaleOrders", {})).status, 404);
  assert.equal((await post("constructor", {})).status, 404);
  const get = await fetch(`${base}/api/saveKitchen`);
  assert.equal(get.status, 405);
  const bad = await fetch(`${base}/api/saveKitchen`, { method: "POST", body: "{nope" });
  assert.equal(bad.status, 400);
});

test("answers the CORS preflight", async () => {
  const res = await fetch(`${base}/api/placeOrder`, {
    method: "OPTIONS",
    headers: { Origin: "https://lokma.web.app", "Access-Control-Request-Headers": "authorization,content-type" },
  });
  assert.equal(res.status, 204);
  assert.equal(res.headers.get("access-control-allow-headers"), "authorization,content-type");
});

test("the cron endpoint needs CRON_SECRET", async () => {
  delete process.env.CRON_SECRET;
  assert.equal((await fetch(`${base}/api/cron/expire`)).status, 401);
  process.env.CRON_SECRET = "s3cret-for-test";
  assert.equal((await fetch(`${base}/api/cron/expire`, { headers: { Authorization: "Bearer wrong" } })).status, 401);
  const ok = await fetch(`${base}/api/cron/expire`, { headers: { Authorization: "Bearer s3cret-for-test" } });
  assert.equal(ok.status, 200);
  assert.equal(typeof (await ok.json()).expired, "number");
  delete process.env.CRON_SECRET;
});

test("photo upload tickets are signed for the caller's folder only", async () => {
  delete process.env.CLOUDINARY_URL;
  const off = await post("photoUploadTicket", {}, cook.token);
  assert.equal(off.body.error.message, "LOKMA_PHOTOS_OFF");

  process.env.CLOUDINARY_URL = "cloudinary://123456:topsecret@democloud";
  const r = await post("photoUploadTicket", {}, cook.token);
  assert.equal(r.status, 200, JSON.stringify(r.body));
  const t = r.body.result;
  assert.equal(t.upload_url, "https://api.cloudinary.com/v1_1/democloud/image/upload");
  assert.ok(t.path.startsWith(`${cook.uid}/`));
  assert.equal(t.fields.public_id, `photos/${t.path}`);
  assert.equal(t.fields.api_key, "123456");
  assert.ok(!JSON.stringify(t).includes("topsecret"));
  const { api_key, signature, ...signed } = t.fields;
  assert.equal(signature, signParams(signed, "topsecret"));
  delete process.env.CLOUDINARY_URL;

  assert.equal((await post("photoUploadTicket", {})).status, 401);
});

test("signature matches Cloudinary's documented example", () => {
  const sig = signParams(
    { eager: "w_400,h_300,c_pad|w_260,h_200,c_crop", public_id: "sample_image", timestamp: 1315060510 },
    "abcd",
  );
  assert.equal(sig, "bfd09f95f331f558cbd1320e67aa8d488770583e");
  assert.equal(sig, createHash("sha1")
    .update("eager=w_400,h_300,c_pad|w_260,h_200,c_crop&public_id=sample_image&timestamp=1315060510abcd")
    .digest("hex"));
});

test("login codes are emailed through Brevo, and that code signs in", async () => {
  const realFetch = globalThis.fetch;
  const sent = [];
  globalThis.fetch = async (url, init) => {
    if (String(url).startsWith("https://api.brevo.com/")) {
      sent.push({ url: String(url), init });
      return new Response(JSON.stringify({ messageId: "<x@brevo>" }), { status: 201 });
    }
    return realFetch(url, init);
  };
  try {
    delete process.env.BREVO_API_KEY;
    const noKey = await post("sendLoginCode", { email: "nokey@example.com" });
    assert.equal(noKey.body.error.message, "LOKMA_EMAIL_NOT_SENT");

    process.env.BREVO_API_KEY = "xkeysib-test";
    process.env.LOGIN_EMAIL_FROM = "lokma.sender@gmail.com";
    const r = await post("sendLoginCode", { email: "New.Person@Example.com" });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(sent.length, 1);
    const { url, init } = sent[0];
    assert.equal(url, "https://api.brevo.com/v3/smtp/email");
    assert.equal(init.method, "POST");
    assert.equal(init.headers["api-key"], "xkeysib-test");
    const body = JSON.parse(init.body);
    assert.equal(body.sender.email, "lokma.sender@gmail.com");
    assert.deepEqual(body.to, [{ email: "new.person@example.com" }]);
    const code = /(\d{6})/.exec(body.htmlContent)[1];

    const v = await post("verifyLoginCode", { email: "new.person@example.com", code });
    assert.equal(v.status, 200, JSON.stringify(v.body));
    assert.equal(typeof v.body.result.token, "string");

    // Brevo refusing the email is reported, not swallowed.
    globalThis.fetch = async (url, init) =>
      String(url).startsWith("https://api.brevo.com/") ? new Response("{}", { status: 401 }) : realFetch(url, init);
    const refused = await post("sendLoginCode", { email: "other@example.com" });
    assert.equal(refused.body.error.message, "LOKMA_EMAIL_NOT_SENT");
  } finally {
    globalThis.fetch = realFetch;
    delete process.env.BREVO_API_KEY;
    delete process.env.LOGIN_EMAIL_FROM;
  }
});
