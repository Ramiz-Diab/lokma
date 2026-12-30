// AI rules (no model): the same checks as before, on Node.
import { test } from "node:test";
import assert from "node:assert/strict";
import {
  cleanTip,
  clampRange,
  draftRules,
  dropUnknownWords,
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

test("a dish name is searched for, in any language and spelling", () => {
  const rows = [row({ dish_id: "m", name: "مقلوبة دجاج" }), row({ dish_id: "j", name: "مجدّرة مع بصل" }), row({ dish_id: "k", name: "كبة" })];
  const ids = (q) => rankMenu(dropUnknownWords(parseQueryRules(q), rows), rows).map((x) => x.dish_id);
  for (const q of ["مقلوبة", "بدي مقلوبة", "المقلوبة", "מקלובה", "maqluba please"]) assert.deepEqual(ids(q), ["m"], q);
  assert.deepEqual(ids("مجدرة"), ["j"]);
  assert.deepEqual(parseQueryRules("بدي مقلوبة").keywords, ["مقلوبة"]); // shown as typed
  assert.deepEqual(ids("بيتزا"), []);
  assert.equal(ids("إشي للعيلة لحد 50 شيكل").length, 3); // an unknown word next to a price doesn't empty the list
});

test("category words only count as whole words", () => {
  assert.deepEqual(parseQueryRules("עד 50 שקל").tags, []); // "שקל" contains "קל" (light)
  assert.deepEqual(parseQueryRules("מקלובה").tags, []);
  assert.deepEqual(parseQueryRules("משהו קליל ובריא").tags, ["light", "healthy"]);
  assert.deepEqual(parseQueryRules("بالدجاج").tags, ["chicken"]);
});

test("'without X' never asks for X", () => {
  for (const q of ["بدون سمك", "אוכל בלי דגים", "no fish"]) {
    const i = parseQueryRules(q);
    assert.deepEqual(i.tags, [], q);
    assert.deepEqual(i.excludeAllergens, ["fish"], q);
  }
  const rows = [row({ dish_id: "c", tags: ["chicken"] }), row({ dish_id: "v", tags: ["vegan"] })];
  assert.deepEqual(rankMenu(parseQueryRules("بدون جاج"), rows).map((x) => x.dish_id), ["v"]);
  for (const q of ["no red meat", "בלי בשר אדום", "بدون لحمة حمرا"]) {
    const i = parseQueryRules(q);
    assert.ok(!i.tags.includes("meat"), q);
    assert.ok(i.excludeTags?.includes("meat"), q);
  }
  // "Red meat" leaves chicken; chicken asked for by name is never refused.
  for (const q of ["chicken without red meat", "بدي جاج بدون لحمة حمرا", "עוף בלי בשר אדום", "chicken without meat"]) {
    const i = parseQueryRules(q);
    assert.ok(i.tags.includes("chicken"), q);
    assert.ok(!i.tags.includes("vegetarian"), q);
    assert.deepEqual(i.excludeTags, ["meat"], q);
  }
  // A second "no" starts its own refusal.
  for (const q of ["no chicken and no meat", "بدون جاج وبدون لحمة", "בלי עוף ובלי בשר"]) {
    const i = parseQueryRules(q);
    assert.ok(!i.tags.includes("meat") && !i.tags.includes("chicken"), q);
    assert.ok(i.excludeTags?.includes("meat") && i.excludeTags?.includes("chicken"), q);
  }
  // A named red meat ("no beef") leaves chicken.
  for (const q of ["no beef", "בלי בקר", "بدون لحم بقر", "no lamb", "بدون عجل"]) {
    const i = parseQueryRules(q);
    assert.ok(!i.tags.includes("vegetarian"), q);
    assert.ok(!i.excludeTags?.includes("chicken"), q);
    assert.deepEqual(i.keywords, [], q);
    assert.deepEqual(i.excludeTags, ["meat"], q);
  }
  // "Fish without nuts" still asks for fish; an allergy statement stays strict.
  for (const q of ["fish without nuts", "بدي سمك بدون مكسرات"]) {
    const i = parseQueryRules(q);
    assert.ok(i.tags.includes("fish"), q);
    assert.ok(!i.excludeAllergens.includes("fish") && i.excludeAllergens.includes("tree_nuts"), q);
  }
  assert.ok(parseQueryRules("عندي حساسية سمك").excludeAllergens.includes("fish"));
  // Allergen names of several words, and lists with no "and" or comma.
  assert.ok(parseQueryRules("بدون فول سوداني").excludeAllergens.includes("peanuts"));
  assert.ok(parseQueryRules("בלי פירות ים").excludeAllergens.includes("shellfish"));
  for (const q of ["no milk eggs", "بدون حليب بيض"]) {
    const i = parseQueryRules(q);
    assert.ok(i.excludeAllergens.includes("dairy") && i.excludeAllergens.includes("eggs"), q);
  }
  // A comma continues the list of refusals, but a "want" word ends it.
  for (const q of ["no chicken, meat", "بدون جاج، لحمة", "בלי עוף, בשר"]) {
    const i = parseQueryRules(q);
    assert.ok(!i.tags.includes("meat") && !i.tags.includes("chicken"), q);
    assert.ok(i.excludeTags?.includes("meat") && i.excludeTags?.includes("chicken"), q);
  }
  for (const q of ["بدون سمك، بدي لحمة", "بدون سمك وبدي لحمة", "no fish, but i want meat", "בלי דגים, רוצה בשר"]) {
    const i = parseQueryRules(q);
    assert.ok(i.tags.includes("meat"), q);
    assert.deepEqual(i.excludeTags, ["fish"], q);
  }
  const fishLight = parseQueryRules("بدون سمك خفيف");
  assert.deepEqual(fishLight.tags, ["light"]);
  assert.deepEqual(fishLight.excludeTags, ["fish"]);
  const both = parseQueryRules("بدي لحمة بدون حليب");
  assert.deepEqual(both.tags, ["meat"]);
  assert.deepEqual(both.excludeAllergens, ["dairy"]);
});

test("'I don't want X', 'من غير' and 'nut free' refuse X too (FR-103)", () => {
  const menu = [
    row({ dish_id: "nuts", name: "كنافة", tags: ["sweet"], allergens: ["tree_nuts"] }),
    row({ dish_id: "peanut", name: "حلو", tags: ["sweet"], allergens: ["peanuts"] }),
    row({ dish_id: "safe", name: "رز بحليب", tags: ["sweet"], allergens: ["dairy"] }),
  ];
  for (const q of [
    "ما بدي مكسرات", "مش بدي مكسرات", "حلو من غير مكسرات", "حلو من دون مكسرات", "حلو ما بدي أي مكسرات",
    "לא רוצה אגוזים", "אני לא אוכל אגוזים", "I don't want nuts", "i don’t want any nuts", "dont want nuts", "nut free", "nut-free dessert",
  ]) {
    const i = parseQueryRules(q);
    assert.ok(i.excludeAllergens.includes("tree_nuts") && i.excludeAllergens.includes("peanuts"), q);
    assert.ok(!i.keywords.some((k) => /nut|مكسرات|אגוזים/.test(k)), q);
    assert.deepEqual(rankMenu(dropUnknownWords(i, menu), menu).map((r) => r.dish_id), ["safe"], q);
  }
  // What is wanted after the refusal is still wanted.
  const i = parseQueryRules("ما بدي سمك، بدي لحمة");
  assert.deepEqual([i.tags, i.excludeTags], [["meat"], ["fish"]]);
  assert.deepEqual(parseQueryRules("بدي لحمة").tags, ["meat"]);
  assert.ok(!suggestAllergens("coconut, nutmeg").includes("tree_nuts"));
});

test("the price is the number next to the price words", () => {
  assert.equal(parseQueryRules("2 מנות עד 50 שקל").maxPriceAgorot, 5000);
  assert.equal(parseQueryRules("كبة 12 حبة").maxPriceAgorot, undefined);
  assert.equal(parseQueryRules("إشي ب30").maxPriceAgorot, 3000);
  assert.equal(parseQueryRules("something light ₪50").maxPriceAgorot, 5000);
  assert.equal(parseQueryRules("dinner NIS 45").maxPriceAgorot, 4500);
  assert.equal(parseQueryRules("snis 45").maxPriceAgorot, undefined);
  // A price word inside another word is no budget.
  assert.equal(parseQueryRules("كباب 12 حبة").maxPriceAgorot, undefined);
  assert.equal(parseQueryRules("thunder 50").maxPriceAgorot, undefined);
  assert.equal(parseQueryRules("מנה ועד 40").maxPriceAgorot, 4000);
  assert.equal(parseQueryRules("under 25.50 NIS").maxPriceAgorot, 2550);
  assert.equal(parseQueryRules("بأقل من 25.5 شيكل").maxPriceAgorot, 2550);
  assert.equal(parseQueryRules("بأقل من 40").maxPriceAgorot, 4000);
  assert.equal(parseQueryRules("ب30").maxPriceAgorot, 3000);
  assert.equal(parseQueryRules("something light under 50.").maxPriceAgorot, 5000);
  assert.equal(parseQueryRules("₪50.").maxPriceAgorot, 5000);
  assert.equal(parseQueryRules("50 شيكل.").maxPriceAgorot, 5000);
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

test("forecast: a dish that never sold is left out; an unsold weekday uses the overall average", () => {
  const r = (o) => ({ dish_id: "d", dish_name: "x", weekday: 1, days_cooked: 1, portions_sold: 0, portions_made: 5, ...o });
  assert.deepEqual(forecast([r({}), r({ weekday: 2 })], 1), []);
  const [f] = forecast([r({}), r({ weekday: 2, portions_sold: 10, portions_made: 10 })], 1);
  assert.deepEqual([f.basis, f.avg_sold, f.suggested], ["overall", 5, 6]);
});

test("forecast: the 10% buffer has no rounding slip", () => {
  for (const [sold, days, want] of [[50, 1, 55], [100, 2, 55], [6, 1, 7], [10, 1, 11], [1, 4, 1]]) {
    const [f] = forecast([{ dish_id: "d", dish_name: "x", weekday: 1, days_cooked: days, portions_sold: sold, portions_made: sold }], 1);
    assert.equal(f.suggested, want, `${sold}/${days}`);
  }
});

test("the tip never brings its own numbers and fits 160 characters", () => {
  assert.equal(cleanTip("حضّري 10 حصص اليوم", ["مقلوبة"]), null);
  assert.equal(cleanTip("حضّري ١٠ حصص", []), null);
  assert.equal(cleanTip("  ", []), null);
  assert.equal(cleanTip(null, []), null);
  assert.equal(cleanTip("اعرضي مقلوبة\n بكير ", ["مقلوبة"]), "اعرضي مقلوبة بكير");
  assert.equal(cleanTip("Post Mix 7 early", ["Mix 7"]), "Post Mix 7 early");
  const long = cleanTip("كلمة ".repeat(60), []);
  assert.ok(long.length <= 160 && long.endsWith("كلمة…"), long);
});
