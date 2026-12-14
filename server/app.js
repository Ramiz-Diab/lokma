// The Express app, without starting it (server.mjs starts it; the tests use it directly).
import express from "express";
import logger from "./middleware/logger.js";
import routes from "./routes/index.js";
import { errorHandler, notFound } from "./middleware/errors.js";
import { UPLOAD_DIR } from "./controllers/uploadController.js";

export function createApp({ log = true } = {}) {
  const app = express();
  app.disable("x-powered-by");
  app.use(express.json({ limit: "100kb" }));
  if (log) app.use(logger);

  // The web build of the app calls the API from another origin.
  app.use((req, res, next) => {
    res.set("Access-Control-Allow-Origin", "*");
    res.set("Access-Control-Allow-Headers", "authorization, content-type");
    res.set("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS");
    if (req.method === "OPTIONS") return res.sendStatus(204);
    next();
  });

  app.use("/uploads", express.static(UPLOAD_DIR, { fallthrough: false, maxAge: "7d" }));
  app.use(routes);
  app.use(notFound);
  app.use(errorHandler);
  return app;
}
