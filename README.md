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
| 7 | צ'אט בין הלקוח למטבח | [docs/prd/F7-order-chat.md](docs/prd/F7-order-chat.md) |
| 8 | דירוג אחרי האיסוף ודיווח על בעיה | [docs/prd/F8-reviews-reports.md](docs/prd/F8-reviews-reports.md) |
| 9 | פאנל ניהול | [docs/prd/F9-admin-panel.md](docs/prd/F9-admin-panel.md) |

קובץ ההגשה המאוחד (PDF) נבנה עם `python docs/prd/build_pdf.py`.

## טכנולוגיות
Flutter / Dart (Riverpod, go_router) · Firebase (Firestore, Authentication, Cloud Functions, Storage) · Gemini (לא חובה; בלעדיו האפליקציה עובדת עם כללים קבועים).

## הרצה מקומית
דרישות: Flutter SDK, Node.js 22+, Java 21+ (לאמולטורים של Firebase; ה-Java של Android Studio מתאים), Firebase CLI (`npm i -g firebase-tools`). לא צריך חשבון Firebase.

1. אמולטורים: `cd firebase/functions && npm install && npm run build && cd .. && firebase emulators:start --project demo-lokma` (ממשק: `http://127.0.0.1:4000`).
2. הקובץ `app/env.json` (לא נשמר ב-git): `{"FIREBASE_EMULATOR_HOST": "127.0.0.1"}` (באמולטור אנדרואיד: `10.0.2.2`).
3. נתוני דמו עם תמונות: `node scripts/seed-demo.mjs`
4. הרצת האפליקציה: `cd app` ואז `flutter run -d chrome --dart-define-from-file=env.json`

**כניסה:** קוד בן 6 ספרות במייל, או Google. אין כניסה עם מספר טלפון. בהרצה מקומית לא נשלח מייל: הקוד מופיע ביומן של הפונקציות. הגדרה בפרויקט אמיתי: [docs/auth.md](docs/auth.md).

**חשבונות בדיקה מקומיים** (כפתורי כניסה מהירה במסך הכניסה, בלי מייל):
| תפקיד | מייל | קוד |
|---|---|---|
| טבחית (מטבח מאושר עם מנות) | cook@lokma.test | 101101 |
| לקוח | shopper@lokma.test | 222222 |
| מנהל | admin@lokma.test | 999999 |

## בדיקות
`cd app && flutter test` (בדיקות האפליקציה) · `cd firebase/functions && npm test` (פונקציות וחוקי אבטחה על האמולטורים) · `bash scripts/test-all.sh` (הכול).

## מבנה המאגר
| תיקייה | תוכן |
|---|---|
| `app/` | אפליקציית Flutter |
| `firebase/` | חוקי אבטחה (`firestore.rules`, `storage.rules`), אינדקסים, Cloud Functions (`functions/`) |
| `docs/prd/` | מסמכי ה-PRD לפי פיצ'ר, Wireframes |

אין במאגר סיסמאות או מפתחות: קבצי `.env` ו-`app/env.json` מוחרגים ב-`.gitignore`.

</div>

---

# لُقمة (Lokma)

سوق إلكتروني للأكل البيتي بالناصرة والمنطقة. **Flutter + Firebase + Gemini**.

| المجلد | شو فيه |
|---|---|
| `app/` | التطبيق الحقيقي (Android وiOS وويب للإدارة) |
| `firebase/` | قواعد الحماية (`firestore.rules` و`storage.rules`)، والفهارس، والـCloud Functions مع فحوصاتها |
| `docs/company/` | الـBrief، وبحث المرحلة 0، وخطة البناء |
| `docs/CODE-MAP.md` | **خريطة الكود**: وين كل فيتشر (F1–F6) بالتطبيق والسيرفر |

## التشغيل محلياً (بدون أي حساب)
المتطلبات: Flutter، وNode.js 22، وJava 21+ (الـJava تبع Android Studio بتزبط)، وFirebase CLI (`npm i -g firebase-tools`).

```bash
# 1) شغّل محاكيات Firebase (قاعدة بيانات وتسجيل دخول ودوال وصور، كلها على جهازك)
cd firebase/functions && npm install && npm run build && cd ..
firebase emulators:start --project demo-lokma      # الواجهة: http://127.0.0.1:4000

# 2) اعمل app/env.json (ما بينرفع على git):
#    {"FIREBASE_EMULATOR_HOST": "127.0.0.1"}        لمحاكي أندرويد: "10.0.2.2"

# 3) بيانات تجربة مع صور (بشباك تاني، والمحاكيات شغّالة)
node scripts/seed-demo.mjs

# 4) شغّل التطبيق
cd app
flutter run -d chrome --dart-define-from-file=env.json
```

مفتاح Gemini اختياري: حطّه بـ `firebase/functions/.secret.local` (`GEMINI_API_KEY=...`). بدونه كل إشي بيشتغل بقواعد بسيطة.

**الدخول:** كود من 6 أرقام على الإيميل أو Google. **ما في دخول برقم تلفون.** محلياً ما بيوصل إيميل: الكود بيطلع بسجلّ الدوال.

**حسابات الفحص المحلية** (أزرار الدخول السريع):
| الدور | الإيميل | الكود |
|---|---|---|
| طبّاخة (أم جريس) | cook@lokma.test | 101101 |
| زبون | shopper@lokma.test | 222222 |
| إدارة | admin@lokma.test | 999999 |

## الفحوصات
```bash
bash scripts/test-all.sh                    # كل الفحوصات
cd firebase/functions && npm test           # الدوال وقواعد الحماية ومنع البيع الزايد (على المحاكيات)
cd app && flutter test                      # فحوصات التطبيق لحالها
```

## القواعد اللي ما بتنكسر
1. **ما بيتباع أكتر من الكمية:** `placeOrder` بيفحص وبينقّص الكمية جوّا transaction وحدة بـ Firestore.
2. **ما بيضيع طلب:** كل تغيير حالة بيتسجّل، والطلب المكرّر ما بينحسب مرتين.
3. **الحساسية:** الطبق ما بيبين قبل ما الطبّاخة تأكّد الحساسية.
4. **الخصوصية:** العنوان الدقيق بيبين للزبون بس بعد ما المطبخ يقبل الطلب.
5. **الـAI ما بيقرّر بالأمان:** استثناء الحساسية بالبحث، وحدود الأسعار، والقيم المسموحة، كلها بتنفحص بقواعد ثابتة فوق رد Gemini، والطبّاخة لازم تأكّد الحساسية.
6. **الأسرار:** مفتاح Gemini ومفتاح Brevo على السيرفر بس (متغيرات Vercel)، وأبداً ما بيدخلوا بالتطبيق.
7. **الحماية:** التطبيق بيقرأ من Firestore حسب `firestore.rules`، وكل كتابة إلها قاعدة عمل (طلبات، كميات، أطباق، مطابخ، تقييمات، إدارة) بتمرق من Cloud Functions بس.
