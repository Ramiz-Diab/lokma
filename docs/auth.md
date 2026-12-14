# Sign-in (free): email code + Google. No phone numbers.

Lokma has no phone or SMS sign-in. Users sign in with:

1. **A 6-digit code by email.** The app calls the `sendLoginCode` Cloud Function, which stores a hash of a random code (10 minutes, 5 tries, at most 5 codes an hour) and emails it with [Brevo](https://www.brevo.com) (free: 300 emails a day, no own domain needed). `verifyLoginCode` checks it and returns a Firebase custom token; the app signs in with it. The Firebase user is created on first sign-in. Code: `firebase/functions/src/login.ts`.
2. **Google.** Firebase Authentication's own Google provider. Hidden until you finish the Google setup below.

## Local (Firebase emulators)
- No email is sent. The code is printed in the functions log (`[login code] you@example.com: 123456`).
- Test addresses always use a fixed code, and only on the emulators: `cook@lokma.test` 101101, `cook2@lokma.test` 102102, `cook3@lokma.test` 103103, `shopper@lokma.test` 222222, `shopper2@lokma.test` 333333, `admin@lokma.test` 999999. The login screen shows one-tap buttons for the cook and the shopper.

## Hosted Firebase project (you do these in your own accounts)

**Project**
1. Firebase console: create a project. Firestore: create the database in a European location (e.g. `eur3` or `europe-west1`). The functions run on Vercel (free), so the project stays on the free Spark plan: see docs/deploy-free.md.
2. Project settings > Your apps: add a Web app, an Android app (`com.lokma.lokma`) and an iOS app. Put their public config in `app/env.json`:
   `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_AUTH_DOMAIN`, `FIREBASE_STORAGE_BUCKET`, `FIREBASE_APP_ID_WEB`, `FIREBASE_APP_ID_ANDROID`, `FIREBASE_APP_ID_IOS` (and no `FIREBASE_EMULATOR_HOST`).

**Email code**
1. Brevo: create an account, verify a sender address (Senders) and create an API key. Later, authenticate your own domain so the code comes from `login@<your domain>` and lands in spam less often.
2. Store the key and the sender in Vercel (never in git or the app): `BREVO_API_KEY` and `LOGIN_EMAIL_FROM`, see docs/deploy-free.md.
3. Optional sender address: `LOGIN_EMAIL_FROM=Lokma <login@your-domain>` in `firebase/functions/.env`.
4. Custom tokens need the functions' service account to sign them: Google Cloud console > IAM, give the default compute service account the role **Service Account Token Creator**.

**Google**
1. Firebase console > Authentication > Sign-in method > Google: enable it.
2. Android: add your app's SHA-1 and SHA-256 fingerprints in Project settings.
3. iOS: add the `REVERSED_CLIENT_ID` from `GoogleService-Info.plist` as a URL scheme in Xcode.
4. In `app/env.json` add `"GOOGLE_SIGN_IN": "true"`. The "Continue with Google" button appears.

**Turn off what we don't use:** in Authentication > Sign-in method, keep **Phone** disabled.

## Admins
Admin rights are never set from the app. Run `node scripts/make-admin.mjs <email>` (emulators), or with `--project <id>` and your own service-account key for the real project.
