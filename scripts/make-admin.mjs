// Makes a user an admin (profiles/{uid}.is_admin = true). Admin rights are never set from the app.
// Local emulators:  node scripts/make-admin.mjs someone@example.com
// Real project:     set GOOGLE_APPLICATION_CREDENTIALS to a service-account key of YOUR project,
//                   then run with --project <project-id>. (You run this yourself; keep the key out of git.)
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const require = createRequire(join(dirname(fileURLToPath(import.meta.url)), '../firebase/functions/package.json'));
const args = process.argv.slice(2);
const email = args.find((a) => a.includes('@'));
const pi = args.indexOf('--project');
const project = pi >= 0 ? args[pi + 1] : 'demo-lokma';
if (!email) throw new Error('usage: node scripts/make-admin.mjs <email> [--project <id>]');
if (project === 'demo-lokma') {
  process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
  process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
}
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
initializeApp({ projectId: project });
const user = await getAuth().getUserByEmail(email.toLowerCase());
await getFirestore().doc(`profiles/${user.uid}`).set({ is_admin: true }, { merge: true });
console.log(`${email} is now an admin in ${project}.`);
