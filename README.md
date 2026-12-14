<div dir="rtl">

# לוקמה (Lokma) · שוק אוכל ביתי

אפליקציית Flutter שמחברת בין טבחיות ביתיות בנצרת והסביבה לבין לקוחות שרוצים אוכל ביתי. הטבחית מפרסמת מנות וכמויות לכל יום, הלקוח מזמין לאיסוף או למשלוח, וכל ההזמנה מנוהלת באפליקציה. רכיבי AI עוזרים בחיפוש בשפה חופשית, בכתיבת מנה ובתחזית כמויות, בלי להחליט על בטיחות: מידע האלרגנים הקובע הוא מה שהטבחית אישרה.

**קורס:** פיתוח אפליקציות מובייל חכמות עם AI · מכללת כנרת · **מטלת התקדמות 01**

## מסמכי PRD (ספרינט 01)
| # | פיצ'ר | מסמך |
|---|---|---|
| 1 | חיפוש חכם בשפה חופשית (שאל AI) | [docs/prd/F1-ai-search.md](docs/prd/F1-ai-search.md) |
| 2 | סל קניות והזמנה עם בדיקת אלרגנים | [docs/prd/F2-cart-checkout.md](docs/prd/F2-cart-checkout.md) |
| 3 | מטבחים קרובים ודף מטבח | [docs/prd/F3-nearby-kitchens.md](docs/prd/F3-nearby-kitchens.md) |
| 4 | הוספת מנה עם עזרת AI ואישור אלרגנים | [docs/prd/F4-dish-editor-ai.md](docs/prd/F4-dish-editor-ai.md) |
| 5 | ניהול הזמנות נכנסות במטבח | [docs/prd/F5-kitchen-orders.md](docs/prd/F5-kitchen-orders.md) |
| 6 | תחזית מנות למחר | [docs/prd/F6-portion-forecast.md](docs/prd/F6-portion-forecast.md) |

קובץ ההגשה המאוחד (PDF) נבנה עם `python docs/prd/build_pdf.py`.

## טכנולוגיות
Flutter / Dart (Riverpod, go_router) · Supabase (PostgreSQL, Auth, Realtime, Storage, Edge Functions) · Gemini (לא חובה; בלעדיו האפליקציה עובדת עם כללים קבועים).

## הרצה מקומית
דרישות: Flutter SDK, Docker Desktop, Node.js.

1. הפעלת Supabase מקומי: `npx supabase start`, ואז `npx supabase status -o env` כדי לקבל את `API_URL` ו-`ANON_KEY`.
2. יצירת הקובץ `app/env.json` (לא נשמר ב-git):
   `{"SUPABASE_URL": "http://127.0.0.1:54321", "SUPABASE_ANON_KEY": "<ANON_KEY>"}`
   (באמולטור אנדרואיד: `http://10.0.2.2:54321`)
3. נתוני דמו עם תמונות: `node scripts/seed-demo.mjs`
4. פונקציות ה-AI (בחלון נפרד): `npx supabase functions serve`. מפתח Gemini לא חובה (`supabase/functions/.env.example`).
5. הרצת האפליקציה: `cd app` ואז `flutter run -d chrome --dart-define-from-file=env.json`

**כניסה:** קוד בן 6 ספרות במייל, או Google (חינם, בלי SMS). בהרצה מקומית המיילים לא נשלחים באמת: רואים אותם ב-`http://127.0.0.1:54324`. הגדרת Google ושליחת מיילים בפרויקט מתארח: [docs/auth.md](docs/auth.md).

**חשבונות בדיקה מקומיים** (כפתורי כניסה מהירה במסך הכניסה, בלי מייל):
| תפקיד | טלפון | קוד |
|---|---|---|
| טבחית (מטבח מאושר עם מנות) | 050-0000101 | 101101 |
| לקוח | 050-0000002 | 222222 |

## בדיקות
`cd app && flutter test` (בדיקות האפליקציה) · `bash scripts/test-all.sh` (הכול, עם Supabase מקומי).

## מבנה המאגר
| תיקייה | תוכן |
|---|---|
| `app/` | אפליקציית Flutter |
| `supabase/` | מסד הנתונים (migrations), הרשאות, פונקציות AI |
| `docs/prd/` | מסמכי ה-PRD לפי פיצ'ר, Wireframes |
| `server/` | גרסת שרת Express + MongoDB בפיתוח (עוד לא מחוברת לאפליקציה) |
| `prototype/` | אב טיפוס לתצוגה בלבד |

אין במאגר סיסמאות או מפתחות: קבצי `.env` ו-`app/env.json` מוחרגים ב-`.gitignore`.

</div>

---

# لُقمة (Lokma)

سوق إلكتروني للأكل البيتي بالناصرة والمنطقة. **Flutter + Supabase + Gemini**.

| المجلد | شو فيه |
|---|---|
| `app/` | التطبيق الحقيقي (Android وiOS وويب للإدارة) |
| `supabase/` | قاعدة البيانات (migrations)، والفحوصات، والـEdge Functions |
| `prototype/` | نموذج أولي للعرض بس، **مش للبناء عليه** |
| `docs/company/` | الـBrief، وبحث المرحلة 0، وخطة البناء |

## التشغيل محلياً (بدون أي حساب)
المتطلبات: Flutter وDocker Desktop وNode.js.

```bash
# 1) شغّل Supabase محلياً (أول مرة بتنزّل صور Docker)
npx supabase start
npx supabase status -o env      # بيطبع API_URL وANON_KEY

# 2) اعمل app/env.json (ما بينرفع على git):
#    {"SUPABASE_URL": "http://127.0.0.1:54321", "SUPABASE_ANON_KEY": "<ANON_KEY>"}
#    لتلفون أندرويد على المحاكي استخدم http://10.0.2.2:54321

# 3) شغّل دوال الـAI (بشباك تاني)
#    مفتاح Gemini (اختياري): انسخ supabase/functions/.env.example لـ supabase/functions/.env وحط المفتاح.
#    بدون مفتاح كل إشي بيشتغل بقواعد بسيطة (بحث سريع) بدل Gemini.
npx supabase functions serve

# 4) شغّل التطبيق
cd app
flutter run -d chrome --dart-define-from-file=env.json
```

**أرقام الفحص المحلية** (ما بيوصل SMS حقيقي):
| الدور | الرقم | الكود |
|---|---|---|
| طبّاخة | 050-0000001 | 111111 |
| زبون | 050-0000002 | 222222 |
| إدارة | 050-0000009 | 999999 |

## الفحوصات
```bash
bash scripts/test-all.sh        # كل الفحوصات (بدها Supabase المحلي + functions serve شغّالين)
bash scripts/test-db.sh         # قاعدة البيانات لحالها: الحماية ومنع البيع الزايد (Docker)
cd app && flutter test          # فحوصات التطبيق لحالها
```

## القواعد اللي ما بتنكسر
1. **ما بيتباع أكتر من الكمية:** `place_order` بيقفل صف الكمية قبل ما ينقص.
2. **ما بيضيع طلب:** كل تغيير حالة بيتسجّل، والطلب المكرّر ما بينحسب مرتين.
3. **الحساسية:** الطبق ما بيبين قبل ما الطبّاخة تأكّد الحساسية.
4. **الخصوصية:** العنوان الدقيق بيبين للزبون بس بعد ما المطبخ يقبل الطلب.
5. **الـAI ما بيقرّر بالأمان:** استثناء الحساسية بالبحث، وحدود الأسعار، والقيم المسموحة، كلها بتنفحص بقواعد ثابتة فوق رد Gemini، والطبّاخة لازم تأكّد الحساسية.
6. **الأسرار:** مفتاح Gemini ومفتاح `service_role` بالسيرفر بس، وأبداً ما بيدخلوا بالتطبيق.
