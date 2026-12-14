// Fixed value lists shared by models, controllers and the AI rules.
export const ALLERGENS = [
  "gluten", "dairy", "eggs", "fish", "shellfish", "peanuts",
  "tree_nuts", "soy", "sesame", "celery", "mustard", "sulphites",
];
export const TAGS = [
  "light", "healthy", "vegetarian", "vegan", "sweet", "hearty",
  "meat", "chicken", "fish", "traditional", "spicy",
];
export const LOCALES = ["ar", "he", "en"];
export const KITCHEN_STATUSES = ["pending", "approved", "suspended"];
export const ORDER_STATUSES = ["sent", "accepted", "rejected", "ready", "picked_up", "cancelled"];
export const OPEN_ORDER_STATUSES = ["sent", "accepted", "ready"];
export const FULFILMENTS = ["pickup", "delivery"];
export const REPORT_REASONS = ["food_quality", "allergy", "no_show", "late", "behaviour", "hygiene", "other"];
export const REPORT_STATUSES = ["open", "resolved"];
