# Lokma server (Express + MongoDB)

The Lokma backend as an Express + MongoDB API (the app itself runs on Firebase, `../firebase`),
in the same layout as the course server: `routes → controllers → models`.
The error codes (`LOKMA_*`) are the same ones the app already handles.

## Run it

```powershell
cd server
npm install
copy .env.example .env      # then put a long random JWT_SECRET in .env
docker compose up -d        # local MongoDB on 127.0.0.1:27017 (or install MongoDB Community)
npm run seed                # 3 demo kitchens, 10 dishes with photos, portions for 7 days
npm run dev                 # http://localhost:3000/health
npm test                    # 19 API tests on an in-memory MongoDB (no Docker needed)
```

Sign-in is a 6-digit code by email (no phone numbers). Codes are printed in the console
(`EMAIL_PROVIDER=console`); `EMAIL_PROVIDER=resend` sends real emails. The test addresses in
`OTP_TEST_CODES` have fixed codes (ignored when `NODE_ENV=production`).
`GEMINI_API_KEY` is optional: without it every AI route answers from the built-in rules (`ai: false`).

## Layout

| Folder | What |
|---|---|
| `models/` | Mongoose schemas: users, otp_codes, kitchens, dishes, dish_days, orders (events inside), messages, reviews, reports, ai_usage, counters |
| `controllers/` | One file per area: auth, profile, kitchen, dish, menu, order, admin, ai, upload |
| `routes/` | `authRoute.js` and `index.js` (all the other routes) |
| `services/` | Rules shared by controllers: `orders.js` (no overselling, idempotency, status rules), `access.js` (who may see what, in place of RLS), `otp.js`, `menu.js`, `rules.js` + `gemini.js` (AI), `dates.js` (days in Israel time) |
| `middleware/` | `auth.js` (JWT), `errors.js` (`{ error, details? }`), `logger.js` (morgan) |
| `scripts/seed.js` | Demo data; refuses any database that is not local |

## API

Send `Authorization: Bearer <token>` where a route needs a user. Money is in agorot, days are `YYYY-MM-DD` (Israel time).

| Route | |
|---|---|
| `POST /auth/otp/send` `{email}` · `POST /auth/otp/verify` `{email, code}` → `{token, user, isNew}` | sign-in |
| `GET/PATCH/DELETE /me` | profile; delete is refused while orders are open, then personal data is erased |
| `GET /menu?day=` | what can be ordered that day |
| `GET /kitchens` · `GET /kitchens/:id` · `/:id/dishes?day=` · `/:id/reviews` | public kitchens |
| `POST /kitchens` · `GET/PATCH /kitchens/mine` · `GET /kitchens/mine/dishes` | the cook's kitchen (waits for admin approval) |
| `POST /dishes` · `GET/PATCH/DELETE /dishes/:id` · `PUT /dishes/:id/days/:day` `{portionsTotal}` | dishes and daily portions; `confirmAllergens: true` confirms the allergens |
| `POST /orders` `{kitchenId, forDay, fulfilment, deliveryAddress?, note?, idempotencyKey, items:[{dishId, qty}]}` | place an order (201 new, 200 same key again) |
| `GET /orders` · `GET /orders/kitchen?status=&day=` · `GET /orders/:id` · `PATCH /orders/:id/status` `{to}` | orders for the customer and the cook |
| `GET /orders/:id/pickup-address` · `GET/POST /orders/:id/messages` · `POST /orders/:id/review` · `POST /orders/:id/report` | address (after accept), chat, review (after pickup), report |
| `POST /uploads` (multipart `photo`) → `{path}` | kitchen/dish photo, served under `/uploads/...` |
| `POST /ai/search · /ai/recommend · /ai/explain · /ai/draft · /ai/forecast` | AI (daily limits per user and for all guests) |
| `/admin/overview · /admin/kitchens · /admin/kitchens/:id/status · /admin/reports · /admin/reports/:id/resolve · /admin/statement?month=&feeBps=` | admin only (`ADMIN_PHONES`) |

## Not here yet

- Live updates: polling for now; Socket.IO can come later.
- A verified sending domain in Resend for real sign-in emails (`sendEmail` in `services/otp.js`).
- The Flutter app talks to Firebase, not to this API.
