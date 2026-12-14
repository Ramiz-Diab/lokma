// Shared test setup: an in-memory MongoDB, the app, and shortcuts for the common steps.
import { after, before, beforeEach } from "node:test";
import mongoose from "mongoose";
import { MongoMemoryServer } from "mongodb-memory-server";
import request from "supertest";
import { connectToDatabase, disconnectFromDatabase } from "../config/database.js";
import { createApp } from "../app.js";
import { ilDay } from "../services/dates.js";

/** Test address number i (0..29). */
export function testEmail(i) {
  return `user${String(i).padStart(2, "0")}@lokma.test`;
}

process.env.NODE_ENV = "test";
process.env.JWT_SECRET = "test-secret";
process.env.ADMIN_EMAILS = "admin@lokma.test";
process.env.GEMINI_API_KEY = ""; // AI must work without Gemini
process.env.OTP_TEST_CODES = Array.from({ length: 30 }, (_, i) => `${testEmail(i)}:1111${String(i).padStart(2, "0")}`)
  .concat("admin@lokma.test:999999")
  .join(",");

export const app = createApp({ log: false });
export const api = () => request(app);
export { ilDay };

let mongo;
export function useDatabase() {
  before(async () => {
    mongo = await MongoMemoryServer.create();
    const log = console.log;
    console.log = () => {};
    await connectToDatabase(mongo.getUri("lokma-test"));
    console.log = log;
  });
  beforeEach(async () => {
    await Promise.all(Object.values(mongoose.connection.collections).map((c) => c.deleteMany({})));
  });
  after(async () => {
    await disconnectFromDatabase();
    await mongo?.stop();
  });
}

/** Signs in a test email (index 0..29, or "admin") and returns { token, user, auth }. */
export async function signIn(i) {
  const email = i === "admin" ? "admin@lokma.test" : testEmail(i);
  const code = i === "admin" ? "999999" : `1111${String(i).padStart(2, "0")}`;
  await api().post("/auth/otp/send").send({ email }).expect(200);
  const res = await api().post("/auth/otp/verify").send({ email, code }).expect(200);
  return { ...res.body, auth: { Authorization: `Bearer ${res.body.token}` } };
}

/** A cook with an approved kitchen and one dish with `portions` for today. */
export async function cookWithDish(i, { portions = 5, allergens = ["gluten"], price = 3000, delivers = false } = {}) {
  const cook = await signIn(i);
  const admin = await signIn("admin");
  const k = await api().post("/kitchens").set(cook.auth)
    .send({ name: `مطبخ ${i}`, town: "الناصرة", address: "شارع 1، الناصرة", pickupNotes: "الباب الأزرق", delivers, deliveryFeeAgorot: delivers ? 1000 : 0 })
    .expect(201);
  await api().patch(`/admin/kitchens/${k.body.id}/status`).set(admin.auth).send({ status: "approved" }).expect(200);
  const d = await api().post("/dishes").set(cook.auth)
    .send({ name: "مقلوبة", description: "رز ودجاج", ingredients: "رز، دجاج", priceAgorot: price, tags: ["chicken", "hearty"], allergens, confirmAllergens: true })
    .expect(201);
  await api().put(`/dishes/${d.body.id}/days/${ilDay(0)}`).set(cook.auth).send({ portionsTotal: portions }).expect(200);
  return { cook, admin, kitchen: k.body, dish: d.body };
}

let keySeq = 0;
export const order = (auth, kitchenId, items, extra = {}) =>
  api().post("/orders").set(auth).send({
    kitchenId, forDay: ilDay(0), fulfilment: "pickup", idempotencyKey: `key-${Date.now()}-${keySeq++}`, items, ...extra,
  });
