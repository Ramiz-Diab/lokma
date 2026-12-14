// MongoDB connection with Mongoose. The connection string comes from the environment
// (MONGODB_URI in .env), never from the code.
import mongoose from "mongoose";

export async function connectToDatabase(uri = process.env.MONGODB_URI) {
  if (!uri) throw new Error("MONGODB_URI is not set (see .env.example)");
  await mongoose.connect(uri);
  // Build the indexes the models declare (unique keys guard idempotency and one-kitchen-per-owner).
  await Promise.all(Object.values(mongoose.models).map((m) => m.syncIndexes()));
  console.log("Connected to MongoDB");
  return mongoose.connection;
}

export async function disconnectFromDatabase() {
  await mongoose.disconnect();
}
