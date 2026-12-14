// Seeds DEMO kitchens and dishes (with real photos) into the LOCAL MongoDB, so the app
// looks like it will in real use. Safe to run again: it replaces the demo data.
// Refuses to run against anything other than a local database.
// Usage: npm run seed   (photos come from ../scripts/demo-photos)
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import dotenv from "dotenv";
import { connectToDatabase, disconnectFromDatabase } from "../config/database.js";
import User from "../models/userModel.js";
import Kitchen from "../models/kitchenModel.js";
import Dish from "../models/dishModel.js";
import DishDay from "../models/dishDayModel.js";
import Order from "../models/orderModel.js";
import { ilDay } from "../services/dates.js";

dotenv.config({ quiet: true });
const uri = process.env.MONGODB_URI ?? "";
if (!/^mongodb:\/\/(127\.0\.0\.1|localhost)(:\d+)?\//.test(uri)) {
  console.error(`Refusing to seed demo data into "${uri.replace(/\/\/[^@]*@/, "//***@")}": local database only.`);
  process.exit(1);
}
const here = path.dirname(fileURLToPath(import.meta.url));
const photos = path.resolve(here, "../../scripts/demo-photos");
const uploads = path.resolve(process.env.UPLOAD_DIR ?? path.join(here, "../uploads"));

const demo = [
  {
    email: "cook@lokma.test",
    cook: "أم جريس",
    kitchen: {
      name: "مطبخ أم جريس",
      bio: "أكل بيتي فلسطيني من مطبخ ستّي، كل يوم طبخة طازة.",
      delivers: true,
      deliveryFeeAgorot: 1500,
      ratingAvg: 4.8,
      ratingCount: 37,
    },
    address: "الناصرة، حي الصفافرة",
    dishes: [
      {
        photo: "maqluba", name: "مقلوبة دجاج مع باذنجان وقرنبيط", price: 5500,
        description: "رز مع دجاج وباذنجان وقرنبيط مقلي، مقلوبة بالطنجرة وعليها لوز وصنوبر محمّص. بتكفي شخصين.",
        ingredients: "رز، دجاج، باذنجان، قرنبيط، بصل، لوز، صنوبر، بهارات",
        tags: ["chicken", "traditional", "hearty"], allergens: ["tree_nuts"], portions: [8, 6, 0, 8, 10, 6, 8],
      },
      {
        photo: "musakhan", name: "مسخّن بالطابون", price: 6000,
        description: "خبز طابون مع بصل بالسماق وزيت زيتون، ودجاج محمّر من فوق.",
        ingredients: "خبز طابون، دجاج، بصل، سماق، زيت زيتون، صنوبر",
        tags: ["chicken", "traditional", "hearty"], allergens: ["gluten", "tree_nuts"], portions: [2, 5, 5, 0, 5, 5, 6],
      },
      {
        photo: "warak_enab", name: "ملفوف محشي رز ولحمة", price: 4500,
        description: "ورق ملفوف محشي رز ولحمة مفرومة، مطبوخ بالثوم والليمون. حوالي 20 حبة.",
        ingredients: "ملفوف، رز، لحمة عجل مفرومة، ثوم، ليمون، نعنع ناشف",
        tags: ["meat", "traditional"], allergens: [], portions: [6, 0, 6, 6, 0, 6, 6],
      },
      {
        photo: "fattoush", name: "فتوش", price: 2500,
        description: "سلطة خضرا طازة مع خبز محمّص ودبس رمان وسماق.",
        ingredients: "خس، بندورة، خيار، فجل، بقدونس، نعنع، خبز محمّص، سماق، دبس رمان، زيت زيتون",
        tags: ["vegan", "vegetarian", "light", "healthy"], allergens: ["gluten"], portions: [10, 10, 10, 10, 10, 10, 10],
      },
    ],
  },
  {
    email: "cook2@lokma.test",
    cook: "هالة",
    kitchen: {
      name: "بيت الستّ هالة",
      bio: "طبخ صحي وبيتي، بزيت زيتون من أرضنا.",
      delivers: false,
      deliveryFeeAgorot: 0,
      ratingAvg: 4.6,
      ratingCount: 21,
    },
    address: "الناصرة، حي بئر الأمير",
    dishes: [
      {
        photo: "mujaddara", name: "مجدّرة مع بصل مقرمش", price: 3000,
        description: "عدس ورز (أو برغل) مع بصل مقلي مقرمش. بتنطلب مع لبن أو سلطة.",
        ingredients: "عدس، رز، بصل، زيت زيتون، كمّون",
        tags: ["vegan", "vegetarian", "traditional", "healthy"], allergens: [], portions: [8, 8, 8, 8, 8, 8, 8],
      },
      {
        photo: "lentil_soup", name: "شوربة عدس", price: 2000,
        description: "شوربة عدس أحمر بالكمّون والليمون، دافية وخفيفة.",
        ingredients: "عدس أحمر، بصل، جزر، كمّون، ليمون، زيت زيتون",
        tags: ["vegan", "vegetarian", "light", "healthy"], allergens: [], portions: [12, 12, 12, 12, 12, 12, 12],
      },
      {
        photo: "maftoul", name: "مفتول بالدجاج والحمّص", price: 5000,
        description: "مفتول بيتي مع دجاج وحمّص وبصل، ومرقة على جنب.",
        ingredients: "مفتول (قمح)، دجاج، حمّص، بصل، كراوية، بهارات",
        tags: ["chicken", "traditional", "hearty"], allergens: ["gluten"], portions: [0, 5, 5, 5, 0, 5, 5],
      },
      {
        photo: "kubbeh", name: "كبّة مقلية (12 حبة)", price: 4000,
        description: "كبّة برغل محشية لحمة وبصل وصنوبر، مقلية ومقرمشة.",
        ingredients: "برغل، لحمة عجل، بصل، صنوبر، بهارات",
        tags: ["meat", "traditional"], allergens: ["gluten", "tree_nuts"], portions: [3, 6, 6, 6, 6, 6, 6],
      },
    ],
  },
  {
    email: "cook3@lokma.test",
    cook: "سما",
    kitchen: {
      name: "حلويات ومعجنات سما",
      bio: "معجنات وحلو بيتي، بنخبز الصبح بكير.",
      delivers: true,
      deliveryFeeAgorot: 1000,
      ratingAvg: 4.9,
      ratingCount: 52,
    },
    address: "الناصرة، حي الخانوق",
    dishes: [
      {
        photo: "knafeh", name: "كنافة نابلسية بالجبنة", price: 3500,
        description: "كنافة ناعمة بالجبنة النابلسية، قطر وفستق حلبي. صينية صغيرة لـ4.",
        ingredients: "عجينة كنافة، جبنة نابلسية، سمنة، قطر، فستق حلبي",
        tags: ["sweet", "vegetarian", "traditional"], allergens: ["gluten", "dairy", "tree_nuts"], portions: [4, 4, 4, 4, 4, 4, 4],
      },
      {
        photo: "fatayer", name: "فطاير سبانخ (6 حبات)", price: 2500,
        description: "فطاير محشية سبانخ وبصل وسماق وليمون.",
        ingredients: "طحين، سبانخ، بصل، سماق، ليمون، زيت زيتون",
        tags: ["vegan", "vegetarian", "light"], allergens: ["gluten"], portions: [10, 10, 10, 10, 10, 10, 10],
      },
    ],
  },
];

await connectToDatabase(uri);
let dishCount = 0;
for (const cook of demo) {
  const user = await User.findOneAndUpdate(
    { email: cook.email },
    { $set: { fullName: cook.cook, town: "الناصرة" } },
    { upsert: true, returnDocument: "after", setDefaultsOnInsert: true },
  );

  // Start each cook's kitchen fresh (refused if it already has orders: delete those first).
  const old = await Kitchen.findOne({ owner: user._id });
  if (old) {
    if (await Order.exists({ kitchen: old._id })) {
      console.log(`skip ${cook.kitchen.name}: it has orders`);
      continue;
    }
    const dishIds = (await Dish.find({ kitchen: old._id }, { _id: 1 })).map((d) => d._id);
    await DishDay.deleteMany({ dish: { $in: dishIds } });
    await Dish.deleteMany({ kitchen: old._id });
    await old.deleteOne();
    fs.rmSync(path.join(uploads, String(old._id)), { recursive: true, force: true });
  }
  const k = await Kitchen.create({
    owner: user._id, town: "الناصرة", status: "approved", ...cook.kitchen,
    privateInfo: { address: cook.address, pickupNotes: "" },
  });
  fs.mkdirSync(path.join(uploads, String(k._id)), { recursive: true });

  for (const d of cook.dishes) {
    fs.copyFileSync(path.join(photos, `${d.photo}.jpg`), path.join(uploads, String(k._id), `${d.photo}.jpg`));
    const dish = await Dish.create({
      kitchen: k._id, name: d.name, description: d.description, ingredients: d.ingredients,
      priceAgorot: d.price, tags: d.tags, allergens: d.allergens,
      allergensConfirmedAt: new Date(), photoPath: `/uploads/${k._id}/${d.photo}.jpg`,
    });
    await DishDay.insertMany(
      d.portions.map((n, i) => ({ dish: dish._id, kitchen: k._id, day: ilDay(i), portionsTotal: n, portionsLeft: n })),
    );
    dishCount++;
  }
  console.log(`ok   ${cook.kitchen.name}: ${cook.dishes.length} dishes`);
}
console.log(`done: ${demo.length} kitchens, ${dishCount} dishes with photos.`);
await disconnectFromDatabase();
