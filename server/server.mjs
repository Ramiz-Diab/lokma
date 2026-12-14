// Lokma backend: Express + MongoDB. Start with "npm run dev" (see README.md).
import dotenv from "dotenv";
import { connectToDatabase } from "./config/database.js";
import { createApp } from "./app.js";
import { expireStaleOrders } from "./services/orders.js";

dotenv.config({ quiet: true });

const PORT = process.env.PORT || 3000;
if (!process.env.JWT_SECRET || process.env.JWT_SECRET === "change-me") {
  console.error("Set JWT_SECRET in .env (see .env.example)");
  process.exit(1);
}

try {
  await connectToDatabase();
  const app = createApp();
  app.listen(PORT, () => console.log(`Lokma server on http://localhost:${PORT}`));

  // Housekeeping every 15 minutes: orders never answered are closed after their day.
  const sweep = () => expireStaleOrders().then((n) => n && console.log(`expired ${n} stale orders`)).catch(console.error);
  sweep();
  setInterval(sweep, 15 * 60 * 1000).unref();
} catch (error) {
  console.error("failed to start", error);
  process.exit(1);
}
