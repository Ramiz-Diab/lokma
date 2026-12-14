import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { api, cookWithDish, signIn, useDatabase } from "./helpers.js";

describe("AI without Gemini (rules fallback)", () => {
  useDatabase();

  it("search filters out what the user avoids", async () => {
    const { dish } = await cookWithDish(1, { allergens: ["gluten"] });
    const all = await api().post("/ai/search").send({ query: "بدي اشي دجاج" }).expect(200);
    assert.equal(all.body.ai, false);
    assert.ok(all.body.results.some((r) => r.dish_id === dish.id));
    const noGluten = await api().post("/ai/search").send({ query: "دجاج بدون جلوتين" }).expect(200);
    assert.ok(noGluten.body.intent.excludeAllergens.includes("gluten"));
    assert.equal(noGluten.body.results.some((r) => r.dish_id === dish.id), false);

    // The user's saved "always avoid" list applies too.
    const c = await signIn(2);
    await api().patch("/me").set(c.auth).send({ avoidAllergens: ["gluten"] }).expect(200);
    const saved = await api().post("/ai/search").set(c.auth).send({ query: "دجاج" }).expect(200);
    assert.equal(saved.body.results.some((r) => r.dish_id === dish.id), false);
  });

  it("recommend, explain, draft and forecast answer without a model", async () => {
    const { cook, dish } = await cookWithDish(1);
    const rec = await api().post("/ai/recommend").send({}).expect(200);
    assert.ok(Array.isArray(rec.body.results));
    const ex = await api().post("/ai/explain").send({ dishId: dish.id }).expect(200);
    assert.deepEqual(ex.body, { ai: false, text: null });
    await api().post("/ai/explain").send({ dishId: "nope" }).expect(404);

    const d = await api().post("/ai/draft").set(cook.auth).send({ name: "مجدرة", notes: "عدس ورز وبصل" }).expect(200);
    assert.equal(d.body.ai, false);
    assert.ok(d.body.description.length > 0);
    assert.ok(d.body.priceLowAgorot <= d.body.priceHighAgorot);
    const c = await signIn(2);
    assert.equal((await api().post("/ai/draft").set(c.auth).send({ name: "مجدرة" })).body.error, "LOKMA_NO_KITCHEN");

    const f = await api().post("/ai/forecast").set(cook.auth).send({ daysAhead: 1 }).expect(200);
    assert.ok(Array.isArray(f.body.rows));
  });
});
