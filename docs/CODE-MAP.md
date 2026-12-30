# خريطة الكود: وين كل إشي؟

كل فيتشر من الـPRD إله مجلد بنفس الاسم بالتطبيق، وبالسيرفر كمان إذا إله منطق هناك.
القاعدة: **كل صفحة بملف لحالها**، والقطع الصغيرة اللي بتستعملها الصفحة بمجلد `widgets/` جنبها.

## الفيتشرز الست

| الفيتشر | المسؤول | التطبيق (`app/lib/features/`) | السيرفر (`firebase/functions/src/`) | الـPRD |
|---|---|---|---|---|
| F1 البحث الذكي "اسأل AI" | رامز دياب | `f1_ai_search/` | `f1_ai_search/` | [F1](prd/F1-ai-search.md) |
| F2 السلة والطلب | رامز دياب | `f2_cart_checkout/` | `orders.ts` (`placeOrder`) | [F2](prd/F2-cart-checkout.md) |
| F3 المطابخ القريبة | رامز دياب | `f3_nearby_kitchens/` | — (المسافة بتنحسب بالتطبيق: `core/geo.dart`) | [F3](prd/F3-nearby-kitchens.md) |
| F4 محرر الطبق مع AI | مراد مخول | `f4_dish_editor/` | `f4_dish_editor/` + `kitchens.ts` (`saveDish`) | [F4](prd/F4-dish-editor-ai.md) |
| F5 طلبات المطبخ | مراد مخول | `f5_kitchen_orders/` | `orders.ts` (`setOrderStatus`) | [F5](prd/F5-kitchen-orders.md) |
| F6 توقّع الكميات | مراد مخول | `f6_forecast/` | `f6_forecast/` | [F6](prd/F6-portion-forecast.md) |

## التطبيق بالتفصيل

### F1: البحث الذكي
- `ai_search_screen.dart`: صفحة "اسأل AI" (الشات).
- `ai_picks_section.dart`: "الـAI اختارلك هدول" بالصفحة الرئيسية.
- `explain_sheet.dart`: زر "اشرحلي هالطبق".
- `widgets/`: `chat_bubble` (فقاعة رسالة)، `understood_panel` ("فهمت إنك بدك...")، `ai_result_card` (طبق مع سبب اختياره)، `ai_panel` (المربع البنفسجي).

### F2: السلة والطلب
- `cart_screen.dart`: صفحة السلة.
- `cart_provider.dart`: حالة السلة، وزر السلة وشريطها.
- `add_to_cart.dart`: إضافة طبق للسلة (مع فحص المطبخ الواحد والكمية).
- `order_screen.dart`: صفحة الطلب الواحد (الحالة، العنوان، "اطلب كمان مرة").
- `my_orders_tab.dart`: تبويب "طلباتي".
- `order_providers.dart`: البيانات اللي بتقرأها صفحة الطلب.
- `widgets/`: `cart_line_row`، `total_row`، `address_card`، `order_again`.

### F3: المطابخ القريبة
- `nearby_kitchens_section.dart`: "مطابخ قريبة منك" بالرئيسية، مع زر اختيار البلد.
- `kitchen_screen.dart`: صفحة المطبخ (المنيو والتقييمات).

### F4: محرر الطبق مع AI
- `dish_edit_screen.dart`: صفحة إضافة أو تعديل طبق.
- `widgets/`: `dish_photo_picker` (الصورة)، `ai_draft_note` (السعر المقترح)، `tag_picker` (نوع الأكلة)، `allergen_section` (مسببات الحساسية والتأكيد).

### F5: طلبات المطبخ
- `kitchen_orders_view.dart`: قائمة الطلبات عند الطباخة (جديد، قيد التحضير، جاهز).
- `widgets/kitchen_order_card.dart`: بطاقة الطلب مع أزرار قبول ورفض.

### F6: توقّع الكميات
- `forecast_view.dart`: "قديش تحضّري بكرا" لكل طبق.

### الأقسام المشتركة (مش فيتشر من الست)
| المجلد | شو فيه |
|---|---|
| `shell/` | الهيكل والتبويبات تحت (`home_shell`)، والصفحة الرئيسية (`home_tab`) |
| `menu/` | صفحة الطبق (`dish_screen`)، ومنيو اليوم، وبطاقات الأطباق بـ`widgets/` |
| `kitchen/` | تبويب "مطبخي" للطباخة، وإعداد المطبخ، وصف الطبق بالقائمة |
| `auth/` | تسجيل الدخول (`login_screen`)، وصفحة الكود (`otp_screen`)، و`auth_actions` |
| `profile/` | "حسابي" (`profile_tab`)، والترحيب أول مرة، وقائمة الحساسية (`widgets/avoid_card`) |
| `orders/` | الشات مع المطبخ، والتقييم، وتنبيهات تغيّر حالة الطلب |
| `admin/` | لوحة الإدارة: نظرة عامة، المطابخ، البلاغات، كشف الحساب الشهري |

### خارج `features/`
- `core/`: إشي بيستعمله الكل: الألوان والثيم (`theme`)، الاتصال بـFirebase (`backend`)، الأخطاء، المسافة (`geo`)، الحساسية (`avoid`). القطع العامة بـ`core/widgets/`، والملف `core/widgets.dart` بيجيبهن كلهن بسطر واحد.
- `data/`: الموديلات (`models`، `orders`) والـrepositories اللي بتحكي مع Firebase.
- `l10n/`: النصوص بالعربي والعبري والإنجليزي (`app_ar.arb` وأخواتها). بعد أي تعديل: `flutter gen-l10n`.

## السيرفر بالتفصيل
- `ai.ts`: نقطة الدخول الوحيدة للـAI، وبتوزّع على: `f1_ai_search/search.ts` و`f1_ai_search/explain.ts` و`f4_dish_editor/draft.ts` و`f6_forecast/forecast.ts`.
- `ai-shared.ts`: الحد اليومي للطلبات، ولغة الرد، وقراءة منيو اليوم.
- `gemini.ts`: الاتصال بـGemini (والموديل `GEMINI_MODEL`).
- `f1_ai_search/`: فهم الطلب بدون AI:
  - `parse-query.ts`: الدالة الرئيسية.
  - `words.ts`: كلمات كل نوع أكل وحساسية بالثلاث لغات. **هون بتزيد كلمات جديدة.**
  - `refusals.ts`: "بدون X".
  - `price.ts`: الميزانية.
  - `rank.ts`: الترتيب والدمج مع جواب Gemini.
  - `text.ts`: توحيد الكتابة.
  - `types.ts`: الأنواع المشتركة.
- `rules.ts`: بيجمع كل الدوال اللي فوق بملف واحد (الفحوصات بتستعمله).
- `orders.ts`، `kitchens.ts`، `login.ts`، `admin.ts`، `social.ts`، `account.ts`، `photos.ts`: باقي الـCloud Functions، كل ملف لموضوع واحد.
- `common.ts`: الحماية والفحوصات المشتركة.

## الفحوصات
- التطبيق: `cd app; flutter test`
- السيرفر: `cd firebase/functions; npm run test:unit` (البحث)، والكامل مع الـemulators: `node --test --test-concurrency=1 test/*.test.mjs`
