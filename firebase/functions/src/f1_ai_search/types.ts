export const TAGS = [
  "light", "healthy", "vegetarian", "vegan", "sweet", "hearty",
  "meat", "chicken", "fish", "traditional", "spicy",
] as const;

export type Tag = typeof TAGS[number];

export const ALLERGENS = [
  "gluten", "dairy", "eggs", "fish", "shellfish", "peanuts",
  "tree_nuts", "soy", "sesame", "celery", "mustard", "sulphites",
] as const;

export type Allergen = typeof ALLERGENS[number];

export interface Intent {
  maxPriceAgorot?: number;
  tags: Tag[];
  excludeAllergens: Allergen[];
  /** Kinds of dish the customer asked not to get ("بدون جاج"). */
  excludeTags?: Tag[];
  keywords: string[];
}

export interface MenuRow {
  dish_id: string;
  name: string;
  description: string;
  ingredients: string;
  price_agorot: number;
  tags: Tag[];
  allergens: Allergen[];
  portions_left: number;
  kitchen_id: string;
  kitchen_rating: number;
}

export type Reason =
  | { code: "price"; value: number }
  | { code: "tag"; value: Tag }
  | { code: "without"; value: Allergen }
  | { code: "keyword"; value: string }
  | { code: "taste"; value: Tag }
  | { code: "kitchen_again" }
  | { code: "top_rated" };

export interface Ranked {
  dish_id: string;
  score: number;
  reasons: Reason[];
}

export const isTag = (x: unknown): x is Tag => typeof x === "string" && (TAGS as readonly string[]).includes(x);

export const isAllergen = (x: unknown): x is Allergen =>
  typeof x === "string" && (ALLERGENS as readonly string[]).includes(x);
