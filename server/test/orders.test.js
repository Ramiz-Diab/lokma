import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { api, cookWithDish, ilDay, order, signIn, useDatabase } from "./helpers.js";

const left = async (dishId) => {
  const m = await api().get("/menu").expect(200);
  return m.body.items.find((i) => i.dish.id === dishId)?.day.portionsLeft;
};

describe("orders", () => {
  useDatabase();

  it("never sells more portions than there are, even when orders race", async () => {
    const { kitchen, dish } = await cookWithDish(1, { portions: 5 });
    const customers = await Promise.all([2, 3, 4, 5, 6, 7].map(signIn));
    const results = await Promise.all(customers.map((c) => order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 2 }])));
    const ok = results.filter((r) => r.status === 201);
    const sold = results.filter((r) => r.body.error === "LOKMA_SOLD_OUT");
    assert.equal(ok.length, 2);
    assert.equal(sold.length, 4);
    assert.equal(sold[0].status, 409);
    assert.equal(await left(dish.id), 1);
  });

  it("a retry with the same key returns the same order, taken once", async () => {
    const { kitchen, dish } = await cookWithDish(1, { portions: 5 });
    const c = await signIn(2);
    const body = { kitchenId: kitchen.id, forDay: ilDay(0), idempotencyKey: "same-key-123", items: [{ dishId: dish.id, qty: 2 }] };
    const [a, b] = await Promise.all([
      api().post("/orders").set(c.auth).send(body),
      api().post("/orders").set(c.auth).send(body),
    ]);
    assert.equal(a.body.id, b.body.id);
    assert.deepEqual([a.status, b.status].sort(), [200, 201]);
    assert.equal(await left(dish.id), 3);
    assert.equal(a.body.totalAgorot, 6000);
  });

  it("refuses bad orders with clear codes", async () => {
    const { cook, kitchen, dish } = await cookWithDish(1);
    const c = await signIn(2);
    assert.equal((await order(cook.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }])).body.error, "LOKMA_OWN_KITCHEN");
    assert.equal((await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 0 }])).body.error, "LOKMA_BAD_QTY");
    assert.equal((await order(c.auth, kitchen.id, [])).body.error, "LOKMA_BAD_ITEMS");
    assert.equal((await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }], { forDay: ilDay(-1) })).body.error, "LOKMA_BAD_DAY");
    assert.equal((await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }], { fulfilment: "delivery" })).body.error, "LOKMA_NO_DELIVERY");
    // A dish whose allergens are not confirmed cannot be ordered.
    await api().patch(`/dishes/${dish.id}`).set(cook.auth).send({ allergens: ["gluten", "dairy"] }).expect(200);
    const r = await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }]);
    assert.equal(r.status, 409);
    assert.equal(r.body.error, "LOKMA_DISH_UNAVAILABLE");
  });

  it("delivery needs an address and adds the fee", async () => {
    const { kitchen, dish } = await cookWithDish(1, { delivers: true });
    const c = await signIn(2);
    assert.equal((await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }], { fulfilment: "delivery" })).body.error, "LOKMA_ADDRESS_REQUIRED");
    const r = await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }], { fulfilment: "delivery", deliveryAddress: "شارع 5" });
    assert.equal(r.status, 201);
    assert.equal(r.body.totalAgorot, 4000);
  });

  it("follows the status rules and gives portions back on reject/cancel", async () => {
    const { cook, kitchen, dish } = await cookWithDish(1, { portions: 5 });
    const c = await signIn(2);
    const o1 = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 2 }])).body;
    // The customer cannot accept; the cook cannot jump to picked_up.
    assert.equal((await api().patch(`/orders/${o1.id}/status`).set(c.auth).send({ to: "accepted" })).body.error, "LOKMA_BAD_TRANSITION");
    assert.equal((await api().patch(`/orders/${o1.id}/status`).set(cook.auth).send({ to: "picked_up" })).body.error, "LOKMA_BAD_TRANSITION");
    await api().patch(`/orders/${o1.id}/status`).set(cook.auth).send({ to: "rejected" }).expect(200);
    assert.equal(await left(dish.id), 5);

    const o2 = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }])).body;
    await api().patch(`/orders/${o2.id}/status`).set(c.auth).send({ to: "cancelled" }).expect(200);
    assert.equal(await left(dish.id), 5);

    const o3 = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 3 }])).body;
    for (const to of ["accepted", "ready", "picked_up"]) {
      await api().patch(`/orders/${o3.id}/status`).set(cook.auth).send({ to }).expect(200);
    }
    const done = await api().get(`/orders/${o3.id}`).set(c.auth).expect(200);
    assert.equal(done.body.status, "picked_up");
    assert.deepEqual(done.body.events.map((e) => e.to), ["sent", "accepted", "ready", "picked_up"].slice(done.body.events[0].to === "sent" ? 0 : 1));
    assert.equal(await left(dish.id), 2);
  });

  it("a stranger cannot see someone else's order", async () => {
    const { kitchen, dish } = await cookWithDish(1);
    const c = await signIn(2);
    const stranger = await signIn(3);
    const o = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }])).body;
    await api().get(`/orders/${o.id}`).set(stranger.auth).expect(404);
    await api().get(`/orders/${o.id}/messages`).set(stranger.auth).expect(404);
  });

  it("the pickup address stays private until the cook accepts", async () => {
    const { cook, kitchen, dish } = await cookWithDish(1);
    const c = await signIn(2);
    const pub = await api().get(`/kitchens/${kitchen.id}`).expect(200);
    assert.equal(JSON.stringify(pub.body).includes("شارع 1"), false);
    const menu = await api().get("/menu").expect(200);
    assert.equal(JSON.stringify(menu.body).includes("شارع 1"), false);

    const o = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }])).body;
    await api().get(`/orders/${o.id}/pickup-address`).set(c.auth).expect(403);
    await api().patch(`/orders/${o.id}/status`).set(cook.auth).send({ to: "accepted" }).expect(200);
    const addr = await api().get(`/orders/${o.id}/pickup-address`).set(c.auth).expect(200);
    assert.equal(addr.body.address, "شارع 1، الناصرة");
    assert.equal(addr.body.pickupNotes, "الباب الأزرق");
  });

  it("cannot lower portions below what was sold", async () => {
    const { cook, kitchen, dish } = await cookWithDish(1, { portions: 5 });
    const c = await signIn(2);
    await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 3 }]).expect(201);
    const r = await api().put(`/dishes/${dish.id}/days/${ilDay(0)}`).set(cook.auth).send({ portionsTotal: 2 });
    assert.equal(r.body.error, "LOKMA_BELOW_SOLD");
    const ok = await api().put(`/dishes/${dish.id}/days/${ilDay(0)}`).set(cook.auth).send({ portionsTotal: 8 }).expect(200);
    assert.equal(ok.body.portionsLeft, 5);
  });

  it("reviews only after pickup, and they update the rating", async () => {
    const { cook, kitchen, dish } = await cookWithDish(1);
    const c = await signIn(2);
    const o = (await order(c.auth, kitchen.id, [{ dishId: dish.id, qty: 1 }])).body;
    assert.equal((await api().post(`/orders/${o.id}/review`).set(c.auth).send({ stars: 5 })).body.error, "LOKMA_NOT_PICKED_UP");
    for (const to of ["accepted", "ready", "picked_up"]) await api().patch(`/orders/${o.id}/status`).set(cook.auth).send({ to }).expect(200);
    await api().post(`/orders/${o.id}/review`).set(c.auth).send({ stars: 4, comment: "زاكي" }).expect(200);
    const k = await api().get(`/kitchens/${kitchen.id}`).expect(200);
    assert.equal(k.body.ratingAvg, 4);
    assert.equal(k.body.ratingCount, 1);
    const reviews = await api().get(`/kitchens/${kitchen.id}/reviews`).expect(200);
    assert.equal(reviews.body[0].comment, "زاكي");
    assert.equal("customer" in reviews.body[0], false);
  });
});
