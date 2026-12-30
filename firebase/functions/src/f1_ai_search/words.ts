import { type Tag, type Allergen } from "../f1_ai_search/types.js";
import { normalize } from "../f1_ai_search/text.js";

export const TAG_WORDS: Record<Tag, string[]> = {
  light: ["خفيف", "لايت", "light", "קליל", "קל"],
  healthy: ["صحي", "دايت", "رجيم", "healthy", "diet", "בריא", "דיאט"],
  vegetarian: ["نباتي", "بدون لحم", "vegetarian", "veggie", "צמחוני"],
  vegan: ["فيجن", "نباتي صرف", "vegan", "טבעוני"],
  sweet: ["حلو", "حلويات", "تحليه", "sweet", "dessert", "מתוק", "קינוח"],
  hearty: ["مشبع", "جوعان", "جوعانه", "دسم", "hearty", "filling", "משביע", "רעב"],
  meat: ["لحمه", "لحم", "meat", "beef", "בשר"],
  chicken: ["جاج", "دجاج", "chicken", "עוף"],
  fish: ["سمك", "fish", "דג", "דגים"],
  traditional: ["بلدي", "تراثي", "ستي", "سيتي", "زي اكل امي", "traditional", "homestyle", "מסורתי", "ביתי"],
  spicy: ["حار", "حراق", "spicy", "hot", "חריף"],
};

// Words naming an allergen, in the three languages (normalized forms).
export const ALLERGEN_WORDS: Record<Allergen, string[]> = {
  gluten: ["غلوتين", "جلوتين", "قمح", "gluten", "wheat", "גלוטן", "חיטה"],
  dairy: ["حليب", "لاكتوز", "البان", "dairy", "milk", "lactose", "חלב", "לקטוז"],
  eggs: ["بيض", "egg", "ביצה", "ביצים"],
  fish: ["سمك", "fish", "דג"],
  shellfish: ["قريدس", "جمبري", "shellfish", "shrimp", "פירות ים", "שרימפס"],
  peanuts: ["فستق عبيد", "فول سوداني", "peanut", "בוטנים"],
  tree_nuts: ["مكسرات", "لوز", "جوز", "صنوبر", "فستق", "كاجو", "nut", "nuts", "almond", "walnut", "pine nut", "אגוזים", "שקדים", "צנובר"],
  soy: ["صويا", "soy", "סויה"],
  sesame: ["سمسم", "طحينه", "sesame", "tahini", "שומשום", "טחינה"],
  celery: ["كرفس", "celery", "סלרי"],
  mustard: ["خردل", "mustard", "חרדל"],
  sulphites: ["كبريتيت", "sulphite", "sulfite", "סולפיט"],
};

// Ingredient words that imply an allergen (for the cook's draft suggestions).
export const INGREDIENT_ALLERGENS: Record<Allergen, string[]> = {
  gluten: [...ALLERGEN_WORDS.gluten, "طحين", "عجين", "فطاير", "فطيره", "كبه", "برغل", "خبز", "معكرونه", "مكرونه", "كنافه", "معمول", "فريكه", "شعيريه", "مناقيش", "سمبوسك", "سميد", "flour", "bread", "bulgur", "pasta", "קמח", "לחם", "בורגול"],
  dairy: [...ALLERGEN_WORDS.dairy, "لبن", "جبنه", "جبن", "زبده", "سمنه", "لبنه", "قشطه", "شاكريه", "منسف", "cheese", "butter", "yogurt", "cream", "גבינה", "חמאה", "יוגורט", "שמנת"],
  eggs: [...ALLERGEN_WORDS.eggs, "عجه", "كيك", "cake", "עוגה"],
  fish: [...ALLERGEN_WORDS.fish, "سردين", "تونه", "tuna", "טונה"],
  shellfish: ALLERGEN_WORDS.shellfish,
  peanuts: ALLERGEN_WORDS.peanuts,
  // Not the bare "nut": it is inside "coconut" and "nutmeg".
  tree_nuts: ALLERGEN_WORDS.tree_nuts.filter((w) => w !== "nut"),
  soy: ALLERGEN_WORDS.soy,
  sesame: [...ALLERGEN_WORDS.sesame, "حمص", "hummus", "חומוס"],
  celery: ALLERGEN_WORDS.celery,
  mustard: ALLERGEN_WORDS.mustard,
  sulphites: ALLERGEN_WORDS.sulphites,
};

export const ALLERGY_CUES = ["حساسيه", "ما بقدر", "ممنوع", "free", "allerg", "אלרגי"];

export const AVOID_CUES = ["بدون", "بلا", "حساسيه", "ما بقدر", "ممنوع", "without", "no ", "free", "allerg", "ללא", "בלי", "אלרגי"];

export const NEGATIONS = new Set(["بدون", "بلا", "without", "no", "ללא", "בלי"]);

/** "I don't want", "من غير", "לא רוצה": read as "without". Keep in step with app/lib/core/refusals.dart. */
export const DONT_WANT = new RegExp(
  "(?<![\\p{L}\\p{N}])(?:(?:ما|مش|مو) (?:بدي|بدنا|بحب|باكل)|لا اريد|من (?:غير|دون)|" +
  "לא (?:רוצה|רוצים|אוהב|אוהבת|אוכל|אוכלת)|(?:do not|don['’]?t) (?:want|like|eat))(?![\\p{L}\\p{N}])", "gu");

export const AND_OR = new Set(["او", "و", "ولا", "or", "and", "או"]);

// "Red meat": refusing it leaves chicken allowed.
export const RED = ["احمر", "حمرا", "حمراء", "red", "אדום", "אדומה"].map(normalize);

// Named red meats: refusing one of them leaves chicken allowed too.
export const RED_MEATS = ["beef", "lamb", "veal", "بقر", "عجل", "خروف", "غنم", "בקר", "כבש", "טלה", "עגל"].map(normalize);

// Words that turn a sentence back to what is wanted: "بدون سمك، بدي لحمة".
export const WANT = new Set(["بدي", "بدنا", "بدك", "عبالي", "نفسي", "بس", "لكن", "want", "need", "but", "like", "רוצה", "רוצים", "בא", "אבל"]
  .map(normalize));

// Words that carry no search meaning, so they are never searched for.
export const STOP_WORDS = new Set([
  "بدي", "بدنا", "اشي", "شي", "شو", "في", "فيه", "من", "مع", "علي", "عن", "او", "و", "يا", "ما", "مش", "كل", "اي", "هو", "هي",
  "اليوم", "بكرا", "هلا", "لو", "سمحت", "ممكن", "عندي", "عندك", "عندكم", "انا", "احنا", "لحد", "لغايه", "حتي", "تحت", "اقل", "باقل",
  "شيكل", "شيقل", "شاقل", "شواقل", "اكل", "اكله", "وجبه", "طبق", "غدا", "عشا", "فطور", "نفسي", "جاي", "عبالي", "بالي", "زاكي", "طيب", "كويس",
  "رخيص", "كثير", "كتير", "شوي", "حساسيه", "ممنوع", "بقدر", "يكون", "تكون", "بس", "لالي", "الي", "النا", "جيب", "جيبلي", "اعطيني",
  "i", "a", "an", "the", "want", "need", "something", "anything", "some", "food", "dish", "meal", "for", "with", "to", "of", "and", "or", "me", "my",
  "we", "am", "im", "m", "is", "are", "under", "up", "less", "than", "below", "max", "nis", "ils", "shekel", "shekels", "please", "today", "lunch",
  "dinner", "free", "allergic", "allergy", "good", "cheap", "give", "have", "you", "not", "but", "very",
  "אני", "אנחנו", "רוצה", "רוצים", "משהו", "של", "עם", "עד", "פחות", "מתחת", "שקל", "שקלים", "שח", "ח", "ש", "אוכל", "מנה", "מנות", "היום", "מחר",
  "יש", "לי", "לנו", "בבקשה", "את", "זה", "או", "גם", "טעים", "זול", "אלרגי", "אלרגית", "אלרגיה", "ארוחה", "צהריים", "ערב", "לא", "כל", "בא", "תביא", "נביא",
].map(normalize));

// The same dish in the three languages: menus are mostly in Arabic, customers also write Hebrew or English.
export const SAME_DISH = [
  ["مقلوبه", "מקלובה", "maqluba", "maklouba", "makluba"],
  ["كنافه", "כנאפה", "כנפה", "knafeh", "kunafa", "knafe"],
  ["مجدره", "מג'דרה", "מגדרה", "mujaddara", "majadra"],
  ["مسخن", "מוסחן", "musakhan"],
  ["فتوش", "פטוש", "fattoush"],
  ["كبه", "קובה", "kibbeh", "kubbeh"],
  ["مفتول", "מפתול", "maftoul"],
  ["ملفوف", "כרוב", "cabbage"],
  ["محشي", "ממולא", "ממולאים", "stuffed"],
  ["فطاير", "פטאייר", "מאפה", "fatayer"],
  ["شوربه", "מרק", "soup"],
  ["عدس", "עדשים", "lentil", "lentils"],
  ["سلطه", "סלט", "salad"],
  ["رز", "ארז", "אורז", "rice"],
  ["سبانخ", "תרד", "spinach"],
  ["باذنجان", "חציל", "חצילים", "eggplant"],
  ["جبنه", "גבינה", "cheese"],
  ["حمص", "חומוס", "hummus", "chickpeas"],
  ["منسف", "מנסף", "mansaf"],
].map((g) => g.map(normalize));
