// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'لُقمة';

  @override
  String get tagline => 'أكل بيتي طازة من مطابخ حواليك';

  @override
  String get aiBadge => 'AI';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get retry => 'جرّب مرة تانية';

  @override
  String get loading => 'لحظة...';

  @override
  String get loginTitle => 'سجّل دخولك';

  @override
  String get loginSubtitle => 'رح نبعتلك كود على الإيميل';

  @override
  String get emailLabel => 'الإيميل';

  @override
  String get emailHint => 'name@gmail.com';

  @override
  String get emailInvalid => 'الإيميل مش صحيح. اكتب إيميل زي name@gmail.com';

  @override
  String get orWord => 'أو';

  @override
  String get continueWithGoogle => 'كمّل مع Google';

  @override
  String get changeEmail => 'غيّر الإيميل';

  @override
  String get sendCode => 'ابعتلي الكود';

  @override
  String get otpTitle => 'اكتب الكود';

  @override
  String otpSubtitle(String email) {
    return 'بعتنا كود من 6 أرقام على $email. إذا مش لاقيه، شوف بالـ Spam.';
  }

  @override
  String get otpLabel => 'الكود';

  @override
  String get verify => 'تأكيد';

  @override
  String get otpInvalid => 'الكود غلط أو انتهت صلاحيته';

  @override
  String get resendCode => 'ابعت الكود من جديد';

  @override
  String get onboardingTitle => 'أهلاً فيك بلُقمة';

  @override
  String get nameLabel => 'اسمك';

  @override
  String get nameHint => 'الاسم اللي بيشوفه المطبخ مع طلبك';

  @override
  String get townLabel => 'بلدك';

  @override
  String get nameRequired => 'اكتب اسمك';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabOrders => 'طلباتي';

  @override
  String get tabKitchen => 'مطبخي';

  @override
  String get tabAccount => 'حسابي';

  @override
  String get browseAsGuest => 'تصفّح بدون تسجيل';

  @override
  String get signIn => 'تسجيل دخول';

  @override
  String get signOut => 'تسجيل خروج';

  @override
  String get language => 'اللغة';

  @override
  String get comingSoon => 'قريباً';

  @override
  String get homeSearchHint => 'شو نفسك تاكل اليوم؟ اكتب بكلماتك...';

  @override
  String get todayMenu => 'منيو اليوم من حواليك';

  @override
  String get noDishesYet => 'لسا ما في أطباق منشورة بمنطقتك';

  @override
  String get startKitchenTitle => 'بتطبخي وبدك تبيعي؟';

  @override
  String get startKitchenBody =>
      'افتحي مطبخك على لُقمة، والـAI بيساعدك بالوصف والسعر والكميات.';

  @override
  String get startKitchenCta => 'افتحي مطبخك';

  @override
  String get loginRequired => 'لازم تسجّل دخول أول';

  @override
  String get errGeneric => 'صار خطأ. جرّب كمان شوي';

  @override
  String get errNetwork => 'في مشكلة بالإنترنت';

  @override
  String get errSoldOut => 'خلصت الكمية من هالطبق';

  @override
  String get errKitchenUnavailable => 'هالمطبخ مش متاح هلّق';

  @override
  String get errDishUnavailable => 'هالطبق مش متاح هلّق';

  @override
  String get errBadDay => 'ما بتقدر تطلب لهاليوم';

  @override
  String get errNoDelivery => 'هالمطبخ ما بيوصّل';

  @override
  String get errAddressRequired => 'اكتب عنوان التوصيل';

  @override
  String get errOwnKitchen => 'ما بتقدر تطلب من مطبخك';

  @override
  String get errForbidden => 'ما عندك صلاحية لهالعملية';

  @override
  String get errBadTransition => 'ما بتقدر تغيّر حالة الطلب هيك';

  @override
  String errBelowSold(String sold) {
    return 'ما بتقدري تنزّلي الكمية تحت اللي انباع ($sold)';
  }

  @override
  String get errConfig =>
      'التطبيق مش موصول بـ Firebase. شغّله مع env.json (شوف README)';

  @override
  String get kitchenSetupTitle => 'افتحي مطبخك';

  @override
  String get kitchenEditTitle => 'معلومات المطبخ';

  @override
  String get kitchenName => 'اسم المطبخ';

  @override
  String get kitchenNameHint => 'مثلاً: مطبخ أم سليم';

  @override
  String get kitchenBio => 'كلمتين عنك وعن أكلك';

  @override
  String get kitchenAddress => 'العنوان الدقيق للاستلام';

  @override
  String get kitchenAddressNote =>
      'العنوان ما بيبين لحدا إلا للزبون اللي قبلتي طلبه';

  @override
  String get pickupNotes => 'ملاحظات للاستلام (اختياري)';

  @override
  String get pickupNotesHint => 'مثلاً: الطابق التاني، دقّي الجرس';

  @override
  String get delivers => 'بوصّل للزباين';

  @override
  String get deliveryFee => 'سعر التوصيل';

  @override
  String get kitchenPending =>
      'مطبخك بانتظار موافقة فريق لُقمة. فيكي تجهّزي المنيو من هلّق.';

  @override
  String get kitchenSuspended => 'مطبخك موقوف مؤقتاً. احكي معنا.';

  @override
  String get kitchenApproved => 'مطبخك مفتوح للزباين ✓';

  @override
  String get fieldRequired => 'هالخانة مطلوبة';

  @override
  String get myDishes => 'أطباقي';

  @override
  String get addDish => 'طبق جديد';

  @override
  String get editDish => 'تعديل الطبق';

  @override
  String get noDishes => 'لسا ما زدتي أطباق. ابلشي بأول طبق!';

  @override
  String get dishName => 'اسم الطبق';

  @override
  String get dishNameHint => 'مثلاً: مقلوبة بالجاج';

  @override
  String get dishIngredients => 'المكوّنات';

  @override
  String get dishIngredientsHint => 'رز، جاج، باذنجان، لوز...';

  @override
  String get dishDescription => 'وصف الطبق';

  @override
  String get price => 'السعر';

  @override
  String get priceInvalid => 'اكتبي سعر بين 1 و1000 ₪';

  @override
  String get tags => 'شو بيوصفه؟';

  @override
  String get allergensTitle => 'مسببات الحساسية';

  @override
  String get allergensHelp =>
      'اختاري كل إشي موجود بالطبق. هاي المعلومة بيعتمد عليها ناس عندهم حساسية.';

  @override
  String get allergensConfirm =>
      'أكّدت إنه قائمة الحساسية صحيحة وكاملة لهالطبق';

  @override
  String get allergensMustConfirm =>
      'لازم تأكّدي مسببات الحساسية قبل ما الطبق يبين';

  @override
  String get allergensNotConfirmed => 'الحساسية مش مؤكّدة · الطبق مخفي';

  @override
  String get dishHidden => 'مخفي';

  @override
  String get dishActive => 'ظاهر بالمنيو';

  @override
  String get addPhoto => 'زيدي صورة';

  @override
  String get changePhoto => 'غيّري الصورة';

  @override
  String get deleteDish => 'احذفي الطبق';

  @override
  String get deleteDishConfirm => 'أكيد بدك تحذفي هالطبق؟';

  @override
  String get dishHiddenInstead =>
      'الطبق انطلب قبل، فخفيناه من المنيو بدل ما ينحذف.';

  @override
  String get delete => 'حذف';

  @override
  String get aiWriteForMe => 'اكتبلي وصف واقترح سعر';

  @override
  String get portionsFor => 'الصحون ليوم';

  @override
  String portionsLeft(int left, int total) {
    return 'ضل $left من $total';
  }

  @override
  String get notCooking => 'مش طابخة';

  @override
  String get setPortions => 'كم صحن؟';

  @override
  String get today => 'اليوم';

  @override
  String get tomorrow => 'بكرة';

  @override
  String get saved => 'انحفظ ✓';

  @override
  String get allergen_gluten => 'غلوتين (قمح)';

  @override
  String get allergen_dairy => 'حليب ومشتقاته';

  @override
  String get allergen_eggs => 'بيض';

  @override
  String get allergen_fish => 'سمك';

  @override
  String get allergen_shellfish => 'مأكولات بحرية';

  @override
  String get allergen_peanuts => 'فول سوداني';

  @override
  String get allergen_treeNuts => 'مكسرات';

  @override
  String get allergen_soy => 'صويا';

  @override
  String get allergen_sesame => 'سمسم/طحينة';

  @override
  String get allergen_celery => 'كرفس';

  @override
  String get allergen_mustard => 'خردل';

  @override
  String get allergen_sulphites => 'كبريتيت';

  @override
  String get tag_light => 'خفيف';

  @override
  String get tag_healthy => 'صحي';

  @override
  String get tag_vegetarian => 'نباتي';

  @override
  String get tag_vegan => 'نباتي صرف';

  @override
  String get tag_sweet => 'حلو';

  @override
  String get tag_hearty => 'مشبع';

  @override
  String get tag_meat => 'لحمة';

  @override
  String get tag_chicken => 'جاج';

  @override
  String get tag_fish => 'سمك';

  @override
  String get tag_traditional => 'أكلة بلدية';

  @override
  String get tag_spicy => 'حرّاق';

  @override
  String get soldOut => 'خلص';

  @override
  String onlyLeft(int n) {
    return 'ضل $n بس!';
  }

  @override
  String available(int n) {
    return 'متوفّر $n';
  }

  @override
  String km(String n) {
    return '$n كم';
  }

  @override
  String reviewsCount(int n) {
    return '$n تقييم';
  }

  @override
  String get pickFromKitchen => 'استلام من المطبخ';

  @override
  String kitchenDelivers(String fee) {
    return 'المطبخ بيوصّل (+$fee)';
  }

  @override
  String get noDeliveryPickupOnly => 'استلام بس (هالمطبخ ما بيوصّل)';

  @override
  String get whenLabel => 'إمتى بدك ياه؟';

  @override
  String get howLabel => 'كيف بتستلم؟';

  @override
  String get quantity => 'الكمية';

  @override
  String get noteLabel => 'ملاحظة للمطبخ (اختياري)';

  @override
  String get noteHint => 'مثلاً: بدون بصل';

  @override
  String get deliveryAddressLabel => 'عنوان التوصيل';

  @override
  String get payOnPickup => 'الدفع كاش أو Bit وقت الاستلام';

  @override
  String orderCta(String total) {
    return 'اطلب · $total';
  }

  @override
  String get addressPrivacyNote =>
      'العنوان الدقيق بيبين بس بعد ما المطبخ يقبل طلبك';

  @override
  String get ingredientsLabel => 'المكوّنات';

  @override
  String allergensConfirmedBy(String cook) {
    return 'أكّدتها $cook بنفسها';
  }

  @override
  String get noKnownAllergens => 'ما فيه مسببات حساسية معروفة حسب المطبخ';

  @override
  String get allergyAdvice =>
      'إذا عندك حساسية شديدة، احكي مع المطبخ قبل ما تطلب.';

  @override
  String get orderPlaced => 'انبعت طلبك ✓';

  @override
  String orderTitle(int n) {
    return 'طلب #$n';
  }

  @override
  String get status_sent => 'انبعت، بستنّى المطبخ';

  @override
  String get status_accepted => 'المطبخ قبل الطلب';

  @override
  String get status_rejected => 'المطبخ اعتذر';

  @override
  String get status_ready => 'جاهز للاستلام';

  @override
  String get status_picked_up => 'تم الاستلام';

  @override
  String get status_cancelled => 'انلغى';

  @override
  String get pickupAddress => 'عنوان الاستلام';

  @override
  String get cancelOrder => 'إلغاء الطلب';

  @override
  String get cancelOrderConfirm => 'أكيد بدك تلغي الطلب؟';

  @override
  String get yes => 'آه';

  @override
  String get no => 'لأ';

  @override
  String get noOrdersYet => 'لسا ما طلبت إشي';

  @override
  String get orderRejectedInfo => 'المطبخ اعتذر عن هالطلب. ما انخصم منك إشي.';

  @override
  String forDay(String day) {
    return 'ليوم $day';
  }

  @override
  String get deliveryFeeLine => 'توصيل';

  @override
  String get totalLine => 'المجموع';

  @override
  String get kitchenMenu => 'منيو المطبخ';

  @override
  String get kitchenOrdersTab => 'الطلبات';

  @override
  String get kitchenMenuTab => 'المنيو';

  @override
  String get newOrders => 'طلبات جديدة';

  @override
  String get inProgress => 'قيد التحضير';

  @override
  String get doneOrders => 'خلصت';

  @override
  String get noKitchenOrders =>
      'ما في طلبات لهلّق. أول ما يجي طلب رح يبين هون فوراً.';

  @override
  String get accept => 'قبول';

  @override
  String get decline => 'اعتذار';

  @override
  String get markReady => 'جاهز ✓';

  @override
  String get markPickedUp => 'الزبون استلم';

  @override
  String get noShow => 'الزبون ما إجا';

  @override
  String get newOrderArrived => 'وصلك طلب جديد!';

  @override
  String orderStatusChanged(String status) {
    return 'طلبك صار: $status';
  }

  @override
  String get declineConfirm => 'أكيد بدك تعتذري عن الطلب؟ الكمية بترجع للمنيو.';

  @override
  String get cancelAcceptedConfirm =>
      'أكيد بدك تلغي هالطلب؟ الزبون رح يشوف إنه انلغى، والكمية بترجع للمنيو.';

  @override
  String get noShowConfirm => 'تسجيل إنه الزبون ما إجا؟ الطلب بينلغى.';

  @override
  String deliveryTo(String address) {
    return 'توصيل لـ: $address';
  }

  @override
  String get pickupOrder => 'استلام من المطبخ';

  @override
  String get expectedIncome => 'دخل متوقّع';

  @override
  String get ordersToday => 'طلبات اليوم';

  @override
  String get chat => 'محادثة';

  @override
  String get chatWithKitchen => 'احكي مع المطبخ';

  @override
  String get chatWithCustomer => 'احكي مع الزبون';

  @override
  String get chatPrivacy => 'أرقام التلفون مخفية، والحكي بس من جوّا لُقمة';

  @override
  String get typeMessage => 'اكتب رسالة...';

  @override
  String get noMessages => 'ما في رسائل لهلّق. ابدأ المحادثة';

  @override
  String get rateTitle => 'كيف كان الأكل؟';

  @override
  String get rateCommentHint => 'احكي للناس عن تجربتك (اختياري)';

  @override
  String get submitReview => 'ابعت التقييم';

  @override
  String get thanksForReview => 'شكراً على تقييمك!';

  @override
  String get yourReview => 'تقييمك';

  @override
  String get recentReviews => 'شو حكوا الزباين';

  @override
  String get askLokma => 'اسأل لُقمة';

  @override
  String get searchHint => 'مثلاً: بدي إشي خفيف وصحي بأقل من 40 شيكل';

  @override
  String get searchThinking => 'لُقمة عم تدوّرلك بين المطابخ...';

  @override
  String get understoodTitle => 'فهمت إنك بدك:';

  @override
  String get understoodNothing =>
      'ما لقطت تفاصيل محددة، فهاي الأطباق المتوفّرة.';

  @override
  String foundN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'لقيتلك $n طبق',
      few: 'لقيتلك $n أطباق',
      two: 'لقيتلك طبقين',
      one: 'لقيتلك طبق واحد',
    );
    return '$_temp0';
  }

  @override
  String get noResults =>
      'ما لقيت إشي بهالمواصفات. جرّب ترفع الميزانية أو تشيل شرط.';

  @override
  String get basicSearch => 'بحث سريع';

  @override
  String get searchExamples => 'اكتب زي ما بتحكي مع صاحبك';

  @override
  String get exLight => 'خفيف وصحي بأقل من 40 شيكل';

  @override
  String get exHearty => 'إشي بلدي مشبع';

  @override
  String get exSweet => 'حلو بدون مكسرات';

  @override
  String get exVeg => 'نباتي بدون غلوتين';

  @override
  String rPrice(String price) {
    return '✓ $price ضمن ميزانيتك';
  }

  @override
  String rWithout(String what) {
    return 'بدون $what';
  }

  @override
  String rTaste(String what) {
    return 'لأنك بتحب: $what';
  }

  @override
  String get rKitchenAgain => 'من مطبخ طلبت منه قبل';

  @override
  String get rTopRated => 'تقييمه عالي';

  @override
  String maxPrice(String price) {
    return 'لحد $price';
  }

  @override
  String get forYou => 'مقترح إلك';

  @override
  String get explainDish => 'اشرحلي هالطبق';

  @override
  String get explainTitle => 'شرح الطبق';

  @override
  String get explainDisclaimer =>
      'الـAI بيساعد بالشرح، بس المعلومة المعتمدة عن الحساسية هي اللي أكّدها المطبخ.';

  @override
  String explainFallback(String dish, String kitchen, String ingredients) {
    return '$dish من $kitchen. $ingredients';
  }

  @override
  String explainIngredients(String list) {
    return 'المكوّنات: $list.';
  }

  @override
  String get aiDrafting => 'عم بكتب...';

  @override
  String get aiDraftDone => 'جهّزتلك وصف واقتراح. راجعيهم وعدّلي براحتك.';

  @override
  String get aiDraftNeedName => 'اكتبي اسم الطبق أول';

  @override
  String suggestedPrice(String low, String high) {
    return 'السعر المقترح: $low–$high';
  }

  @override
  String marketPrice(String price) {
    return 'أطباق مشابهة بالمنطقة بتنباع بحوالي $price';
  }

  @override
  String get aiAllergenNote =>
      'الـAI اقترح مسببات حساسية. راجعيها وأكّديها بنفسك.';

  @override
  String get replaceDescription => 'بدك أستبدل الوصف الموجود؟';

  @override
  String get replace => 'استبدل';

  @override
  String get forecastTab => 'توقّعات';

  @override
  String forecastTitle(String day) {
    return 'شو تحضّري ليوم $day؟';
  }

  @override
  String get forecastEmpty =>
      'لسا ما في مبيعات كفاية للتوقّع. بعد كم يوم بيع رح تبين هون اقتراحات.';

  @override
  String cookN(int n) {
    return 'حضّري $n صحون';
  }

  @override
  String forecastBasisWeekday(String n) {
    return 'بنفس اليوم بالأسابيع الماضية بعتي بالمعدّل $n';
  }

  @override
  String forecastBasisOverall(String n) {
    return 'بالمعدّل بتبيعي $n باليوم';
  }

  @override
  String leftoverAvg(String n) {
    return 'بيضل بالمعدّل $n صحن';
  }

  @override
  String get confidenceLow => 'تقدير أولي';

  @override
  String get applySuggestion => 'اعتمدي';

  @override
  String get applied => 'تم ✓';

  @override
  String get forecastHonest => 'التوقّعات بتصير أدق كل ما يزيد عدد الطلبات.';

  @override
  String get reportProblem => 'بلّغ عن مشكلة';

  @override
  String get reportTitle => 'شو المشكلة؟';

  @override
  String get reportDetails => 'احكيلنا أكتر (اختياري)';

  @override
  String get reportSend => 'ابعت البلاغ';

  @override
  String get reportSent => 'وصلنا بلاغك، فريق لُقمة رح يتابعه';

  @override
  String get reason_food_quality => 'جودة الأكل';

  @override
  String get reason_allergy => 'حساسية أو مكوّن مش مذكور';

  @override
  String get reason_no_show => 'حدا ما إجا';

  @override
  String get reason_late => 'تأخير';

  @override
  String get reason_behaviour => 'تصرّف مش لائق';

  @override
  String get reason_hygiene => 'نظافة';

  @override
  String get reason_other => 'إشي تاني';

  @override
  String get adminPanel => 'لوحة الإدارة';

  @override
  String get adminOverview => 'نظرة عامة';

  @override
  String get adminKitchens => 'المطابخ';

  @override
  String get adminReports => 'البلاغات';

  @override
  String get adminStatements => 'كشف شهري';

  @override
  String get statPending => 'بانتظار الموافقة';

  @override
  String get statApproved => 'مطابخ فعّالة';

  @override
  String get statOrdersToday => 'طلبات اليوم';

  @override
  String get statOpenOrders => 'طلبات مفتوحة';

  @override
  String get statOpenReports => 'بلاغات مفتوحة';

  @override
  String get statCustomers => 'زباين طلبوا';

  @override
  String get approve => 'موافقة';

  @override
  String get suspend => 'إيقاف';

  @override
  String get reactivate => 'إعادة تفعيل';

  @override
  String get kitchenStatusPending => 'بانتظار';

  @override
  String get kitchenStatusApproved => 'فعّال';

  @override
  String get kitchenStatusSuspended => 'موقوف';

  @override
  String get suspendConfirm => 'إيقاف هالمطبخ؟ أطباقه رح تختفي عن الزباين.';

  @override
  String get privateAddress => 'العنوان (خاص)';

  @override
  String get noReports => 'ما في بلاغات مفتوحة';

  @override
  String get resolve => 'تم الحل';

  @override
  String get resolveNote => 'ملاحظة (اختياري)';

  @override
  String get resolved => 'محلول';

  @override
  String get showResolved => 'اعرض المحلولة كمان';

  @override
  String orderRef(int n) {
    return 'طلب #$n';
  }

  @override
  String get month => 'الشهر';

  @override
  String get feeRate => 'نسبة الرسوم %';

  @override
  String get completedOrders => 'طلبات مكتملة';

  @override
  String get gross => 'المبيعات';

  @override
  String get fee => 'الرسوم';

  @override
  String get declinedShort => 'اعتذارات';

  @override
  String get noShowsShort => 'ما إجوا';

  @override
  String get totals => 'المجموع';

  @override
  String get noStatement => 'ما في طلبات بهالشهر';

  @override
  String get adminOnly => 'هاي الصفحة للإدارة بس';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'حذف حسابك نهائياً؟';

  @override
  String get deleteAccountBody =>
      'رح ينحذف اسمك ورقمك ورسائلك ومطبخك (إذا عندك). الطلبات القديمة بتضل بالسجلات بدون أي معلومة عنك. ما في رجعة.';

  @override
  String get deleteAccountConfirm => 'آه، احذف حسابي';

  @override
  String get accountDeleted => 'انحذف حسابك. منتمنالك كل خير';

  @override
  String get errOpenOrders =>
      'في طلبات لسا مفتوحة. خلّصها أو ألغيها قبل ما تحذف الحساب.';

  @override
  String get tabAsk => 'اسأل AI';

  @override
  String get homeAskTitle => 'اسأل الـAI شو تاكل';

  @override
  String avoidChip(String list) {
    return 'الـAI بيتجنّب: $list';
  }

  @override
  String get avoidChipNone => 'ما حدّدت شو بتتجنّب';

  @override
  String get edit => 'تعديل';

  @override
  String get allFilter => 'الكل';

  @override
  String get aiPicks => 'الـAI اختارلك هدول';

  @override
  String aiPicksSub(String list) {
    return 'على ذوقك، وما في إشي فيه $list.';
  }

  @override
  String get aiPicksSubNone => 'حسب طلباتك وذوقك';

  @override
  String flagSafe(String list) {
    return 'AI: آمن إلك، بدون $list';
  }

  @override
  String flagHas(String list) {
    return 'AI: فيه $list، وإنت بتتجنّبه';
  }

  @override
  String get avoidNuts => 'مكسرات وفول سوداني';

  @override
  String get avoidMore => 'حساسيات أقل شيوعاً';

  @override
  String get avoidLess => 'خبّي الأقل شيوعاً';

  @override
  String get avoidTitle => 'شو بيتجنّب الـAI عنك';

  @override
  String get avoidBody =>
      'الـAI بيفحص كل منيو وكل جواب وكل طلب على هالقائمة. ما حدا غيرك بيشوفها.';

  @override
  String get avoidGuest => 'سجّل دخول منشان تحفظ شو بتتجنّب.';

  @override
  String dishWarn(String list) {
    return 'هالطبق فيه $list، وإنت بتتجنّبه. اسأل الطبّاخة قبل ما تطلب.';
  }

  @override
  String dishSafe(String list) {
    return 'الـAI فحص الطبق: ما فيه $list.';
  }

  @override
  String get listJoin => ' و';

  @override
  String get cooksMenuToday => 'منيو اليوم من حواليك';

  @override
  String get orderAiSent => 'وصل طلبك للمطبخ';

  @override
  String get kitchenBadge => 'طبّاخ/ة';

  @override
  String get aiHelper => 'مساعد الـAI';

  @override
  String askSub(String list) {
    return 'كل جواب بينفحص على: $list.';
  }

  @override
  String askHidden(int n, String list) {
    return 'خبّيت $n أطباق فيها $list، لأنك بتتجنّبه.';
  }

  @override
  String get cartTitle => 'سلتك';

  @override
  String get viewCart => 'شوف السلة';

  @override
  String cartItems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n طبق',
      many: '$n طبق',
      few: '$n أطباق',
      two: 'طبقين',
      one: 'طبق واحد',
    );
    return '$_temp0';
  }

  @override
  String get cartEmpty => 'سلتك فاضية.';

  @override
  String addToCart(String total) {
    return 'زيد للسلة · $total';
  }

  @override
  String addedToCart(String name) {
    return 'انضاف $name للسلة';
  }

  @override
  String get newCartTitle => 'تبلّش سلة جديدة؟';

  @override
  String newCartBody(String kitchen) {
    return 'سلتك فيها أكل من $kitchen ليوم تاني أو من مطبخ تاني. كل طلب بيكون من مطبخ واحد وليوم واحد. بدك تفضّي السلة وتزيد هالطبق؟';
  }

  @override
  String get newCartYes => 'آه، سلة جديدة';

  @override
  String get cartFull => 'السلة فيها 20 صنف، هاد الحد للطلب الواحد.';

  @override
  String cartWarn(String names, String list) {
    return '$names: فيه $list، وإنت بتتجنّبه.';
  }

  @override
  String get removeIt => 'شيله من السلة';

  @override
  String cartSafe(String list) {
    return 'الـAI فحص سلتك: ما في $list.';
  }

  @override
  String get cartSafeNone => 'الـAI فحص سلتك. ما في إشي لازم تنتبه عليه.';

  @override
  String get subtotalLine => 'الأكل';

  @override
  String cartFrom(String kitchen, String day) {
    return 'من $kitchen · $day';
  }

  @override
  String get oneLess => 'واحد أقل';

  @override
  String get oneMore => 'واحد كمان';

  @override
  String get photoTip =>
      'الأطباق اللي إلها صورة حقيقية بتنطلب أكتر. صوّري الطبق بضو النهار ومن فوق.';

  @override
  String get noPhotoYet => 'بدون صورة: زيدي صورة';

  @override
  String get nearbyKitchens => 'مطابخ قريبة منك';

  @override
  String kmAway(String km) {
    return '$km كم';
  }

  @override
  String noKitchensInRadius(String km) {
    return 'ما في مطابخ فاتحة هلأ ضمن $km كم.';
  }

  @override
  String widenRadius(String km) {
    return 'وسّع البحث لـ$km كم';
  }

  @override
  String get chooseTown => 'اختار بلدك';

  @override
  String get townUnknownHint => 'اختار بلدك لنرتّب المطابخ حسب المسافة.';

  @override
  String dishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أطباق',
      two: 'طبقين',
      one: 'طبق واحد',
    );
    return '$_temp0';
  }

  @override
  String upToPrice(String price) {
    return 'لحد $price';
  }

  @override
  String get kitchenNotTakingOrders => 'المطبخ مش مستقبل طلبات هلأ.';

  @override
  String get kitchenUnavailable => 'المطبخ مش موجود أو مش متاح.';

  @override
  String get menuTitle => 'المنيو';

  @override
  String get noDishesThisDay => 'ما في أطباق بهاليوم.';

  @override
  String get reviewsTitle => 'التقييمات';

  @override
  String get noReviewsYet => 'لسا ما في تقييمات.';

  @override
  String get orderAgain => 'اطلب مرة ثانية';

  @override
  String reorderUnavailable(String names) {
    return 'مش متوفر اليوم: $names';
  }

  @override
  String get reorderNothing => 'ولا طبق من هالطلب متوفر اليوم.';

  @override
  String get smartSearchFallback =>
      'البحث الذكي مش متاح هلأ، هاي نتايج بحث عادي.';

  @override
  String get continueAsGuest => 'كمّل كضيف';

  @override
  String otpWrongLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الكود غلط، ضلّ $count محاولات',
      one: 'الكود غلط، ضلّت محاولة وحدة',
    );
    return '$_temp0';
  }

  @override
  String get otpLocked => 'محاولات كتير. اطلب رمز جديد بعد شوي.';

  @override
  String get otpTooSoon => 'استنّى شوي قبل ما تطلب رمز جديد';

  @override
  String resendIn(int seconds) {
    return 'إعادة الإرسال بعد $seconds ث';
  }

  @override
  String get devAccountsTitle => 'حسابات للتجربة (بس على الجهاز المحلي)';

  @override
  String get loginAsSeller => 'دخول كبائع';

  @override
  String get loginAsShopper => 'دخول كمتسوق';
}
