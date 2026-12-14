import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { api, cookWithDish, order, signIn, useDatabase } from "./helpers.js";

describe("account and admin", () => {
  useDatabase();

  it("account deletion waits for open orders, then erases personal data", async () => {
    const { cook, kitchen, dish } = await cookWithDish(1);
    const c = await signIn(2);
    await api().patch("/me").set(c.auth).send({ fullName: "سامي" }).expect(200);
    const o = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }])).body;
    assert.equal((await api().delete("/me").set(c.auth)).body.error, "LOKMA_OPEN_ORDERS");
    await api().post(`/orders/${o.id}/messages`).set(c.auth).send({ body: "مرحبا" }).expect(201);
    await api().patch(`/orders/${o.id}/status`).set(c.auth).send({ to: "cancelled" }).expect(200);
    await api().delete("/me").set(c.auth).expect(200);
    await api().get("/me").set(c.auth).expect(401);
    // The cook still sees the order, without the customer's details.
    const seen = await api().get(`/orders/${o.id}`).set(cook.auth).expect(200);
    assert.equal(seen.body.customer, null);
    assert.equal(seen.body.customerName, "");
    const msgs = await api().get(`/orders/${o.id}/messages`).set(cook.auth).expect(200);
    assert.equal(msgs.body[0].body, "—");
  });

  it("the monthly statement counts picked-up orders and applies the fee", async () => {
    const { cook, admin, kitchen, dish } = await cookWithDish(1, { portions: 10, price: 5000 });
    const c = await signIn(2);
    const o = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 2 }])).body;
    for (const to of ["accepted", "ready", "picked_up"]) await api().patch(`/orders/${o.id}/status`).set(cook.auth).send({ to }).expect(200);
    const r = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }])).body;
    await api().patch(`/orders/${r.id}/status`).set(cook.auth).send({ to: "rejected" }).expect(200);

    const month = o.forDay.slice(0, 7);
    const s = await api().get(`/admin/statement?month=${month}&feeBps=1000`).set(admin.auth).expect(200);
    const row = s.body.rows.find((x) => x.kitchenId === kitchen.id);
    assert.equal(row.completedOrders, 1);
    assert.equal(row.grossAgorot, 10000);
    assert.equal(row.feeAgorot, 1000);
    assert.equal(row.declined, 1);
    await api().get("/admin/statement?feeBps=9999").set(admin.auth).expect(400);
  });

  it("a pending kitchen is hidden until an admin approves it", async () => {
    const cook = await signIn(1);
    const admin = await signIn("admin");
    const k = await api().post("/kitchens").set(cook.auth).send({ name: "مطبخ جديد", town: "الناصرة", address: "شارع 9" }).expect(201);
    await api().get(`/kitchens/${k.body.id}`).expect(404);
    await api().get(`/kitchens/${k.body.id}`).set(cook.auth).expect(200);
    assert.equal((await api().post("/kitchens").set(cook.auth).send({ name: "ثاني", town: "الناصرة", address: "x y z" })).body.error, "LOKMA_KITCHEN_EXISTS");
    await api().patch(`/admin/kitchens/${k.body.id}/status`).set(admin.auth).send({ status: "approved" }).expect(200);
    await api().get(`/kitchens/${k.body.id}`).expect(200);
  });
});
