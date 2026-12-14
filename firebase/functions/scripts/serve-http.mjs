// Local stand-in for Vercel: serves the functions over HTTP (src/http.ts) against the
// running emulators, so the app can be tried exactly as production calls it.
//   npm run build && node scripts/serve-http.mjs      (emulators must be running)
//   then run the app with --dart-define=API_BASE_URL=http://127.0.0.1:3001
import { createServer } from "node:http";
import { createRequire } from "node:module";

process.env.GCLOUD_PROJECT ??= "demo-lokma";
process.env.FIRESTORE_EMULATOR_HOST ??= "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= "127.0.0.1:9099";
process.env.FIREBASE_STORAGE_EMULATOR_HOST ??= "127.0.0.1:9199";
process.env.FUNCTIONS_EMULATOR = "true"; // local test accounts and console login codes
process.env.CRON_SECRET ??= "local-cron";

const require = createRequire(import.meta.url);
const { initializeApp, getApps } = require("firebase-admin/app");
if (getApps().length === 0) initializeApp({ projectId: process.env.GCLOUD_PROJECT, storageBucket: "demo-lokma.appspot.com" });
const { callableHandler, cronHandler } = require("../lib/http.js");

const port = Number(process.env.PORT ?? 3001);
createServer((req, res) => (req.url?.startsWith("/api/cron/") ? cronHandler : callableHandler)(req, res))
  .listen(port, "127.0.0.1", () => console.log(`Lokma API on http://127.0.0.1:${port}/api/<name>`));
