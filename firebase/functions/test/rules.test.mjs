// AI rules (no model): the same checks as before, on Node.
import { test } from "node:test";
import assert from "node:assert/strict";
import {
  clampRange,
  draftRules,
  forecast,
  mergeIntents,
  parseQueryRules,
  rankMenu,
  recommend,
  suggestAllergens,
} from "../lib/rules.js";

const row = (o) => ({
  dish_id: "d",
  name: "",
  description: "",
  ingredients: "",
  price_agorot: 4000,
  tags: [],
  allergens: [],
  portions_left: 5,
  kitchen_id: "k",
  kitchen_rating: 4.5,
  ...o,
});

test("parses Arabic price + tags with Arabic-Indic digits", () => {
  const i = parseQueryRules("بدي إشي خفيف وصحي بأقل من ٤٠ شيكل");
  assert.deepEqual(i.maxPriceAgorot, 4000);
  assert.ok(i.tags.includes("light") && i.tags.includes("healthy"));
});

test("parses Hebrew and English", () => {
  const he = parseQueryRules("משהו בריא עד 50 שקל בלי גלוטן");
  assert.deepEqual(he.maxPriceAgorot, 5000);
  assert.ok(he.tags.includes("healthy"));
  assert.ok(he.excludeAllergens.includes("gluten"));
  const en = parseQueryRules("something sweet without nuts");
  assert.ok(en.tags.includes("sweet"));
  assert.ok(en.excludeAllergens.includes("tree_nuts") && en.excludeAllergens.includes("peanuts"));
});

test("'بدون لحم' means vegetarian, not meat", () => {
  const i = parseQueryRules("غدا بدون لحم");
  assert.ok(i.tags.includes("vegetarian"));
  assert.ok(!i.tags.includes("meat"));
});

test("allergen words without an avoid cue are not exclusions", () => {
  assert.deepEqual(parseQueryRules("بدي كنافة بالجبنة").excludeAllergens, []);
});

test("merge keeps rule exclusions even if the model missed them", () => {
  const rules = parseQueryRules("حلو بدون مكسرات");
  const merged = mergeIntents({ tags: ["sweet"], excludeAllergens: [] }, rules);
  assert.ok(merged.excludeAllergens.includes("tree_nuts"));
  assert.ok(merged.excludeAllergens.includes("peanuts"));
});

test("merge drops invalid model output", () => {
  // deno-lint-ignore no-explicit-any
  const merged = mergeIntents({ tags: ["pizza"], maxPriceAgorot: 5, excludeAllergens: ["plutonium"] }, {
    tags: [],
    excludeAllergens: [],
    keywords: [],
  });
  assert.deepEqual(merged.tags, []);
  assert.deepEqual(merged.maxPriceAgorot, undefined);
  assert.deepEqual(merged.excludeAllergens, []);
});

test("rankMenu hard-filters price, allergens and sold-out", () => {
  const rows = [
    row({ dish_id: "cheap-light", price_agorot: 3000, tags: ["light"] }),
    row({ dish_id: "pricey-light", price_agorot: 5000, tags: ["light"] }),
    row({ dish_id: "nutty-light", price_agorot: 3000, tags: ["light"], allergens: ["tree_nuts"] }),
    row({ dish_id: "soldout-light", price_agorot: 3000, tags: ["light"], portions_left: 0 }),
    row({ dish_id: "heavy", price_agorot: 3000, tags: ["hearty"] }),
  ];
  const r = rankMenu({ maxPriceAgorot: 4000, tags: ["light"], excludeAllergens: ["tree_nuts"], keywords: [] }, rows);
  assert.deepEqual(r.map((x) => x.dish_id), ["cheap-light"]);
  assert.ok(r[0].reasons.some((x) => x.code === "without"));
});

test("keywords match dish text", () => {
  const rows = [row({ dish_id: "m", name: "مقلوبة بالجاج" }), row({ dish_id: "k", name: "كبة" })];
  const r = rankMenu({ tags: [], excludeAllergens: [], keywords: ["مقلوبه"] }, rows);
  assert.deepEqual(r.map((x) => x.dish_id), ["m"]);
});

test("recommend favours past kitchens and tastes", () => {
  const rows = [
    row({ dish_id: "again", kitchen_id: "k1", tags: ["sweet"] }),
    row({ dish_id: "taste", kitchen_id: "k2", tags: ["chicken"] }),
    row({ dish_id: "none", kitchen_id: "k3", tags: ["fish"], kitchen_rating: 4.0 }),
  ];
  const r = recommend(rows, ["chicken", "chicken"], ["k1"]);
  assert.deepEqual(r.map((x) => x.dish_id).sort(), ["again", "taste"]);
});

test("allergen suggestions from ingredients", () => {
  const a = suggestAllergens("كبة برغل محشية لحمة وصنوبر");
  assert.ok(a.includes("gluten") && a.includes("tree_nuts"));
  assert.ok(suggestAllergens("حمص بالطحينة").includes("sesame"));
});

test("draft fallback uses market median when available", () => {
  const d = draftRules("مقلوبة", "", "ar", 5000);
  assert.deepEqual([d.priceLowAgorot, d.priceHighAgorot], [4300, 5800]);
  assert.ok(d.description.includes("مقلوبة"));
  assert.deepEqual(draftRules("Soup", "", "en").description.startsWith("Home-made"), true);
});

test("clampRange rejects absurd model prices", () => {
  const fb = draftRules("x", "", "ar");
  assert.deepEqual(clampRange(100, 999999, fb), [fb.priceLowAgorot, fb.priceHighAgorot]);
  assert.deepEqual(clampRange(4000, 5000, fb), [4000, 5000]);
});

test("forecast prefers same weekday and adds a 10% buffer", () => {
  const f = forecast([
    { dish_id: "d", dish_name: "مقلوبة", weekday: 5, days_cooked: 2, portions_sold: 20, portions_made: 24 },
    { dish_id: "d", dish_name: "مقلوبة", weekday: 1, days_cooked: 3, portions_sold: 9, portions_made: 15 },
  ], 5);
  assert.deepEqual(f[0].suggested, 11);
  assert.deepEqual(f[0].basis, "weekday");
  assert.deepEqual(f[0].avg_leftover, 2);
  const g = forecast([{ dish_id: "d", dish_name: "x", weekday: 1, days_cooked: 2, portions_sold: 8, portions_made: 10 }], 3);
  assert.deepEqual(g[0].basis, "overall");
  assert.deepEqual(g[0].confidence, "low");
});
