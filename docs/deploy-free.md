# Free launch (no card): Firebase Spark + Vercel + Cloudinary

Decided 2026-12-14 (CEO): everything on free plans, no payment card.

| Part | Where | Free plan |
|:--|:--|:--|
| Database, sign-in, web hosting | Firebase **Spark** (project `lokma-31c69`) | Firestore 50k reads / 20k writes a day, 1 GiB |
| Server functions (`firebase/functions`) | **Vercel Hobby**, project `lokma-api`, region `fra1` | Free, no card. Commercial use is not allowed on Hobby: move to Pro or Firebase Blaze before charging money |
| Dish photos | **Cloudinary Free** | 25 credits a month |
| Login email | **Brevo Free** | 300 emails a day. No own domain needed: the sender is an address you verify in Brevo (e.g. your Gmail). Some codes may land in spam until Lokma has its own domain |
| AI | **Gemini API** free key (Google AI Studio) | Free-tier limits; the app falls back to simple search |

How it fits: the app reads Firestore directly (guarded by `firestore.rules`) and calls the
functions at `API_BASE_URL/api/<name>` (`src/http.ts`, Firebase callable protocol). Vercel
Cron calls `/api/cron/expire` once a day to cancel unanswered orders from past days.
Locally nothing changes: the emulators run everything (`npm test`, `.claude/launch.json`).

## CEO steps (each one is yours: accounts, keys, first deploy)

Already done: Firebase project, Firestore (europe-west1), Google sign-in, web app, the
service-account key (kept outside the repo at `%USERPROFILE%\.lokma\service-account.json`),
and demo data in the real database (3 kitchens `demo-1..3`, 10 dishes, no photos yet):
`node scripts/seed-demo.mjs --real %USERPROFILE%\.lokma\service-account.json`
(set `CLOUDINARY_URL` first to add the photos).

1. **Cloudinary**: create a free account at cloudinary.com. On the dashboard copy the
   *API environment variable* (`cloudinary://...`) and the *cloud name*.
2. **Brevo**: free account at brevo.com. *Senders, domains & dedicated IPs → Senders*: add and verify the address the codes come from (e.g. your Gmail). *SMTP & API → API keys*: create a key.
3. **Gemini**: aistudio.google.com, create an API key.
4. **Firebase service account**: done; the key is at `%USERPROFILE%\.lokma\service-account.json`.
   It is a master key: never send it, never commit it.
5. **Vercel**: create a free account (sign in with GitHub or Google), then in a terminal:
   ```powershell
   cd firebase/functions
   npx vercel login
   npx vercel link --project lokma-api
   ```
6. Set the secrets in Vercel (each command asks for the value; paste it, it is not shown):
   ```powershell
   npx vercel env add FIREBASE_SERVICE_ACCOUNT production   # the whole JSON file content
   npx vercel env add CLOUDINARY_URL production             # cloudinary://key:secret@cloud
   npx vercel env add BREVO_API_KEY production
   npx vercel env add LOGIN_EMAIL_FROM production           # the sender you verified in Brevo
   npx vercel env add GEMINI_API_KEY production
   npx vercel env add CRON_SECRET production                # any long random text
   npx vercel env add ALLOWED_ORIGINS production            # https://lokma-31c69.web.app,https://lokma-31c69.firebaseapp.com
   ```
7. First deploy of the functions: `npx vercel --prod`. It prints the URL
   (e.g. `https://lokma-api.vercel.app`).
8. Tell Claude the Vercel URL and the Cloudinary cloud name (both public). They go into
   `app/env.prod.json` as `API_BASE_URL` and `CLOUDINARY_CLOUD_NAME`.
9. First deploy of the database rules and the web app:
   ```powershell
   cd app
   flutter build web --release --dart-define-from-file=env.prod.json
   cd ../firebase
   firebase login
   firebase deploy --project prod --only firestore,hosting
   ```
   The app is then at https://lokma-31c69.web.app.
10. Make yourself admin (once, after your first sign-in):
    `node scripts/make-admin.mjs <your email>` with the service-account file (see the script).

## Checks after deploy

- `https://<vercel-url>/api/nope` answers `{"error":{"status":"NOT_FOUND"...}}`.
- Sign in with Google on the web app, place an order, upload a dish photo as a cook.
- Vercel dashboard → Cron Jobs shows `/api/cron/expire` daily.
