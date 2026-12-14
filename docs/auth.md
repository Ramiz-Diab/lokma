# Sign-in (free): email code + Google

Lokma has no SMS login. Users sign in with:

1. **A 6-digit code by email.** Free. The app sends the email address, Supabase emails a code, the user types it in (same screen flow as before).
2. **Google.** Free. Hidden until you finish the Google setup below.

The local test-account buttons (cook / customer) still use fixed phone codes from `supabase/config.jsonc`. They only work against the local stack and send nothing.

## Local (`npx supabase start`)
- Emails are not really sent. Open the mail viewer at http://127.0.0.1:54324 to read the code.
- Run the web app on port 3000 so the Google return address matches:
  `flutter run -d chrome --web-port 3000 --dart-define-from-file=env.json`

## Hosted project (supabase.com)
**Email code**
1. Authentication > Emails > Templates: paste `supabase/templates/login_code.html` into **Magic Link** and **Confirm signup** (it shows `{{ .Token }}`, not a link).
2. Supabase's built-in sender is limited to a few emails an hour, fine for a demo. For real users add a free SMTP sender (e.g. Resend, 3,000 emails a month free) in Authentication > Emails > SMTP Settings. The key goes in the dashboard, never in git.

**Google** (you do this in your own accounts)
1. Google Cloud Console > APIs & Services > Credentials > Create OAuth client ID, type **Web application**.
2. Authorized redirect URI: `https://<project-ref>.supabase.co/auth/v1/callback` (local: `http://127.0.0.1:54321/auth/v1/callback`).
3. Supabase > Authentication > Providers > Google: enable it and paste the Client ID and Client secret.
4. Supabase > Authentication > URL Configuration > Redirect URLs: add `com.lokma.lokma://login-callback` and your web address.
5. In `app/env.json` add `"GOOGLE_SIGN_IN": "true"`. The "Continue with Google" button appears.

Locally instead of step 3: set `"enabled": true` under `auth.external.google` in `supabase/config.jsonc` and put `SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID` and `SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET` in a `.env` file (ignored by git), then restart Supabase.
