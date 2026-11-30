import { assert, assertEquals } from "jsr:@std/assert@1";
import {
  clampRange,
  draftRules,
  forecast,
  mergeIntents,
  type MenuRow,
  parseQueryRules,
  rankMenu,
  recommend,
  suggestAllergens,
} from "./rules.ts";

const row = (o: Partial<MenuRow>): MenuRow => ({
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

Deno.test("parses Arabic price + tags with Arabic-Indic digits", () => {
  const i = parseQueryRules("بدي إشي خفيف وصحي بأقل من ٤٠ شيكل");
  assertEquals(i.maxPriceAgorot, 4000);
  assert(i.tags.includes("light") && i.tags.includes("healthy"));
});

Deno.test("parses Hebrew and English", () => {
  const he = parseQueryRules("משהו בריא עד 50 שקל בלי גלוטן");
  assertEquals(he.maxPriceAgorot, 5000);
  assert(he.tags.includes("healthy"));
  assert(he.excludeAllergens.includes("gluten"));
  const en = parseQueryRules("something sweet without nuts");
  assert(en.tags.includes("sweet"));
  assert(en.excludeAllergens.includes("tree_nuts") && en.excludeAllergens.includes("peanuts"));
});

Deno.test("'بدون لحم' means vegetarian, not meat", () => {
  const i = parseQueryRules("غدا بدون لحم");
  assert(i.tags.includes("vegetarian"));
  assert(!i.tags.includes("meat"));
});

Deno.test("allergen words without an avoid cue are not exclusions", () => {
  assertEquals(parseQueryRules("بدي كنافة بالجبنة").excludeAllergens, []);
});

Deno.test("merge keeps rule exclusions even if the model missed them", () => {
  const rules = parseQueryRules("حلو بدون مكسرات");
  const merged = mergeIntents({ tags: ["sweet"], excludeAllergens: [] }, rules);
  assert(merged.excludeAllergens.includes("tree_nuts"));
  assert(merged.excludeAllergens.includes("peanuts"));
});

Deno.test("merge drops invalid model output", () => {
  // deno-lint-ignore no-explicit-any
  const merged = mergeIntents({ tags: ["pizza" as any], maxPriceAgorot: 5, excludeAllergens: ["plutonium" as any] }, {
    tags: [],
    excludeAllergens: [],
    keywords: [],
  });
  assertEquals(merged.tags, []);
  assertEquals(merged.maxPriceAgorot, undefined);
  assertEquals(merged.excludeAllergens, []);
});

Deno.test("rankMenu hard-filters price, allergens and sold-out", () => {
  const rows = [
    row({ dish_id: "cheap-light", price_agorot: 3000, tags: ["light"] }),
    row({ dish_id: "pricey-light", price_agorot: 5000, tags: ["light"] }),
    row({ dish_id: "nutty-light", price_agorot: 3000, tags: ["light"], allergens: ["tree_nuts"] }),
    row({ dish_id: "soldout-light", price_agorot: 3000, tags: ["light"], portions_left: 0 }),
    row({ dish_id: "heavy", price_agorot: 3000, tags: ["hearty"] }),
  ];
  const r = rankMenu({ maxPriceAgorot: 4000, tags: ["light"], excludeAllergens: ["tree_nuts"], keywords: [] }, rows);
  assertEquals(r.map((x) => x.dish_id), ["cheap-light"]);
  assert(r[0].reasons.some((x) => x.code === "without"));
});

Deno.test("keywords match dish text", () => {
  const rows = [row({ dish_id: "m", name: "مقلوبة بالجاج" }), row({ dish_id: "k", name: "كبة" })];
  const r = rankMenu({ tags: [], excludeAllergens: [], keywords: ["مقلوبه"] }, rows);
  assertEquals(r.map((x) => x.dish_id), ["m"]);
});

Deno.test("recommend favours past kitchens and tastes", () => {
  const rows = [
    row({ dish_id: "again", kitchen_id: "k1", tags: ["sweet"] }),
    row({ dish_id: "taste", kitchen_id: "k2", tags: ["chicken"] }),
    row({ dish_id: "none", kitchen_id: "k3", tags: ["fish"], kitchen_rating: 4.0 }),
  ];
  const r = recommend(rows, ["chicken", "chicken"], ["k1"]);
  assertEquals(r.map((x) => x.dish_id).sort(), ["again", "taste"]);
});

Deno.test("allergen suggestions from ingredients", () => {
  const a = suggestAllergens("كبة برغل محشية لحمة وصنوبر");
  assert(a.includes("gluten") && a.includes("tree_nuts"));
  assert(suggestAllergens("حمص بالطحينة").includes("sesame"));
});

Deno.test("draft fallback uses market median when available", () => {
  const d = draftRules("مقلوبة", "", "ar", 5000);
  assertEquals([d.priceLowAgorot, d.priceHighAgorot], [4300, 5800]);
  assert(d.description.includes("مقلوبة"));
  assertEquals(draftRules("Soup", "", "en").description.startsWith("Home-made"), true);
});

Deno.test("clampRange rejects absurd model prices", () => {
  const fb = draftRules("x", "", "ar");
  assertEquals(clampRange(100, 999999, fb), [fb.priceLowAgorot, fb.priceHighAgorot]);
  assertEquals(clampRange(4000, 5000, fb), [4000, 5000]);
});

Deno.test("forecast prefers same weekday and adds a 10% buffer", () => {
  const f = forecast([
    { dish_id: "d", dish_name: "مقلوبة", weekday: 5, days_cooked: 2, portions_sold: 20, portions_made: 24 },
    { dish_id: "d", dish_name: "مقلوبة", weekday: 1, days_cooked: 3, portions_sold: 9, portions_made: 15 },
  ], 5);
  assertEquals(f[0].suggested, 11);
  assertEquals(f[0].basis, "weekday");
  assertEquals(f[0].avg_leftover, 2);
  const g = forecast([{ dish_id: "d", dish_name: "x", weekday: 1, days_cooked: 2, portions_sold: 8, portions_made: 10 }], 3);
  assertEquals(g[0].basis, "overall");
  assertEquals(g[0].confidence, "low");
});
