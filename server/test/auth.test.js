import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { api, signIn, testEmail, useDatabase } from "./helpers.js";

describe("email-code sign-in (no phone numbers)", () => {
  useDatabase();

  it("signs in with the code, creates the user once", async () => {
    const a = await signIn(1);
    assert.equal(a.isNew, true);
    assert.equal(a.user.email, testEmail(1));
    assert.ok(!("phone" in a.user));
    assert.ok(!("_id" in a.user) && a.user.id);
    const me = await api().get("/me").set(a.auth).expect(200);
    assert.equal(me.body.user.id, a.user.id);
    assert.equal(me.body.kitchen, null);
  });

  it("normalizes emails and refuses bad ones, including phone numbers", async () => {
    await api().post("/auth/otp/send").send({ email: "  USER02@Lokma.test " }).expect(200);
    const bad = await api().post("/auth/otp/send").send({ email: "12345" }).expect(400);
    assert.equal(bad.body.error, "LOKMA_BAD_EMAIL");
    const phone = await api().post("/auth/otp/send").send({ phone: "0501234567" }).expect(400);
    assert.equal(phone.body.error, "LOKMA_BAD_EMAIL");
  });

  it("limits resends and wrong attempts", async () => {
    await api().post("/auth/otp/send").send({ email: testEmail(3) }).expect(200);
    const again = await api().post("/auth/otp/send").send({ email: testEmail(3) }).expect(429);
    assert.equal(again.body.error, "LOKMA_OTP_TOO_SOON");
    const wrong = await api().post("/auth/otp/verify").send({ email: testEmail(3), code: "000000" }).expect(400);
    assert.deepEqual(wrong.body, { error: "LOKMA_OTP_WRONG", details: { attemptsLeft: 4 } });
    for (let i = 0; i < 3; i++) await api().post("/auth/otp/verify").send({ email: testEmail(3), code: "000000" });
    const locked = await api().post("/auth/otp/verify").send({ email: testEmail(3), code: "000000" }).expect(429);
    assert.equal(locked.body.error, "LOKMA_OTP_LOCKED");
    // Even the right code no longer works.
    await api().post("/auth/otp/verify").send({ email: testEmail(3), code: "111103" }).expect(429);
  });

  it("rejects missing or forged tokens", async () => {
    await api().get("/me").expect(401);
    await api().get("/me").set({ Authorization: "Bearer nope" }).expect(401);
  });

  it("makes listed emails admins; others are refused from /admin", async () => {
    const admin = await signIn("admin");
    assert.equal(admin.user.isAdmin, true);
    await api().get("/admin/overview").set(admin.auth).expect(200);
    const user = await signIn(4);
    await api().get("/admin/overview").set(user.auth).expect(403);
  });
});
