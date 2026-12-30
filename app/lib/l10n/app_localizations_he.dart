// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppLocalizationsHe extends AppLocalizations {
  AppLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get appName => 'לוקמה';

  @override
  String get tagline => 'אוכל ביתי טרי ממטבחים לידך';

  @override
  String get aiBadge => 'AI';

  @override
  String get continueLabel => 'המשך';

  @override
  String get cancel => 'ביטול';

  @override
  String get save => 'שמירה';

  @override
  String get retry => 'לנסות שוב';

  @override
  String get loading => 'רגע...';

  @override
  String get loginTitle => 'כניסה';

  @override
  String get loginSubtitle => 'נשלח לך קוד במייל';

  @override
  String get emailLabel => 'אימייל';

  @override
  String get emailHint => 'name@gmail.com';

  @override
  String get emailInvalid => 'האימייל לא תקין. הקלד אימייל כמו name@gmail.com';

  @override
  String get orWord => 'או';

  @override
  String get continueWithGoogle => 'המשך עם Google';

  @override
  String get changeEmail => 'שינוי אימייל';

  @override
  String get sendCode => 'שלחו לי קוד';

  @override
  String get otpTitle => 'הקלד את הקוד';

  @override
  String otpSubtitle(String email) {
    return 'שלחנו קוד בן 6 ספרות אל $email. לא מוצא? בדוק בספאם.';
  }

  @override
  String get otpLabel => 'קוד';

  @override
  String get verify => 'אישור';

  @override
  String get otpInvalid => 'הקוד שגוי או שפג תוקפו';

  @override
  String get resendCode => 'שלחו קוד חדש';

  @override
  String get onboardingTitle => 'ברוכים הבאים ללוקמה';

  @override
  String get nameLabel => 'השם שלך';

  @override
  String get nameHint => 'השם שהמטבח יראה עם ההזמנה';

  @override
  String get townLabel => 'יישוב';

  @override
  String get nameRequired => 'נא להזין שם';

  @override
  String get tabHome => 'בית';

  @override
  String get tabOrders => 'ההזמנות שלי';

  @override
  String get tabKitchen => 'המטבח שלי';

  @override
  String get tabAccount => 'החשבון שלי';

  @override
  String get browseAsGuest => 'גלישה בלי הרשמה';

  @override
  String get signIn => 'כניסה';

  @override
  String get signOut => 'יציאה';

  @override
  String get language => 'שפה';

  @override
  String get comingSoon => 'בקרוב';

  @override
  String get homeSearchHint => 'מה בא לך לאכול היום? כתבו במילים שלכם...';

  @override
  String get todayMenu => 'התפריט של היום לידך';

  @override
  String get noDishesYet => 'עדיין אין מנות באזור שלך';

  @override
  String get startKitchenTitle => 'מבשלים ורוצים למכור?';

  @override
  String get startKitchenBody =>
      'פתחו מטבח בלוקמה, וה-AI יעזור בתיאור, במחיר ובכמויות.';

  @override
  String get startKitchenCta => 'פתיחת מטבח';

  @override
  String get loginRequired => 'צריך להתחבר קודם';

  @override
  String get errGeneric => 'משהו השתבש. נסו שוב עוד מעט';

  @override
  String get errNetwork => 'בעיה בחיבור לאינטרנט';

  @override
  String get errSoldOut => 'המנה אזלה';

  @override
  String get errKitchenUnavailable => 'המטבח לא זמין כרגע';

  @override
  String get errDishUnavailable => 'המנה לא זמינה כרגע';

  @override
  String get errBadDay => 'אי אפשר להזמין ליום הזה';

  @override
  String get errNoDelivery => 'המטבח הזה לא עושה משלוחים';

  @override
  String get errAddressRequired => 'נא להזין כתובת למשלוח';

  @override
  String get errOwnKitchen => 'אי אפשר להזמין מהמטבח שלך';

  @override
  String get errForbidden => 'אין לך הרשאה לפעולה הזו';

  @override
  String get errBadTransition => 'אי אפשר לשנות את סטטוס ההזמנה כך';

  @override
  String errBelowSold(String sold) {
    return 'אי אפשר להוריד את הכמות מתחת למה שכבר נמכר ($sold)';
  }

  @override
  String get errConfig =>
      'האפליקציה לא מחוברת ל-Firebase. הריצו עם env.json (ראו README)';

  @override
  String get kitchenSetupTitle => 'פתיחת מטבח';

  @override
  String get kitchenEditTitle => 'פרטי המטבח';

  @override
  String get kitchenName => 'שם המטבח';

  @override
  String get kitchenNameHint => 'לדוגמה: המטבח של אום סלים';

  @override
  String get kitchenBio => 'כמה מילים עלייך ועל האוכל';

  @override
  String get kitchenAddress => 'כתובת מדויקת לאיסוף';

  @override
  String get kitchenAddressNote => 'הכתובת מוצגת רק ללקוח שאישרת את ההזמנה שלו';

  @override
  String get pickupNotes => 'הערות לאיסוף (לא חובה)';

  @override
  String get pickupNotesHint => 'לדוגמה: קומה 2, לצלצל בפעמון';

  @override
  String get delivers => 'אני עושה משלוחים';

  @override
  String get deliveryFee => 'מחיר משלוח';

  @override
  String get kitchenPending =>
      'המטבח ממתין לאישור צוות לוקמה. אפשר כבר להכין את התפריט.';

  @override
  String get kitchenSuspended => 'המטבח מושעה זמנית. צרו איתנו קשר.';

  @override
  String get kitchenApproved => 'המטבח פתוח ללקוחות ✓';

  @override
  String get fieldRequired => 'שדה חובה';

  @override
  String get myDishes => 'המנות שלי';

  @override
  String get addDish => 'מנה חדשה';

  @override
  String get editDish => 'עריכת מנה';

  @override
  String get noDishes => 'עוד לא הוספת מנות. בואי נתחיל!';

  @override
  String get dishName => 'שם המנה';

  @override
  String get dishNameHint => 'לדוגמה: מקלובה עם עוף';

  @override
  String get dishIngredients => 'רכיבים';

  @override
  String get dishIngredientsHint => 'אורז, עוף, חציל, שקדים...';

  @override
  String get dishDescription => 'תיאור המנה';

  @override
  String get price => 'מחיר';

  @override
  String get priceInvalid => 'נא להזין מחיר בין 1 ל-1000 ₪';

  @override
  String get tags => 'מה מתאר אותה?';

  @override
  String get allergensTitle => 'אלרגנים';

  @override
  String get allergensHelp =>
      'סמני כל מה שיש במנה. אנשים עם אלרגיות סומכים על המידע הזה.';

  @override
  String get allergensConfirm => 'אני מאשרת שרשימת האלרגנים נכונה ומלאה';

  @override
  String get allergensMustConfirm => 'חובה לאשר אלרגנים לפני שהמנה תוצג';

  @override
  String get allergensNotConfirmed => 'אלרגנים לא אושרו · המנה מוסתרת';

  @override
  String get dishHidden => 'מוסתרת';

  @override
  String get dishActive => 'מוצגת בתפריט';

  @override
  String get addPhoto => 'הוספת תמונה';

  @override
  String get changePhoto => 'החלפת תמונה';

  @override
  String get deleteDish => 'מחיקת המנה';

  @override
  String get deleteDishConfirm => 'בטוח למחוק את המנה?';

  @override
  String get dishHiddenInstead => 'המנה כבר הוזמנה, לכן היא הוסתרה ולא נמחקה.';

  @override
  String get delete => 'מחיקה';

  @override
  String get aiWriteForMe => 'תכתוב לי תיאור ותציע מחיר';

  @override
  String get portionsFor => 'מנות ליום';

  @override
  String portionsLeft(int left, int total) {
    return 'נשארו $left מתוך $total';
  }

  @override
  String get notCooking => 'לא מבשלת';

  @override
  String get setPortions => 'כמה מנות?';

  @override
  String get today => 'היום';

  @override
  String get tomorrow => 'מחר';

  @override
  String get saved => 'נשמר ✓';

  @override
  String get allergen_gluten => 'גלוטן (חיטה)';

  @override
  String get allergen_dairy => 'חלב ומוצריו';

  @override
  String get allergen_eggs => 'ביצים';

  @override
  String get allergen_fish => 'דגים';

  @override
  String get allergen_shellfish => 'פירות ים';

  @override
  String get allergen_peanuts => 'בוטנים';

  @override
  String get allergen_treeNuts => 'אגוזים';

  @override
  String get allergen_soy => 'סויה';

  @override
  String get allergen_sesame => 'שומשום/טחינה';

  @override
  String get allergen_celery => 'סלרי';

  @override
  String get allergen_mustard => 'חרדל';

  @override
  String get allergen_sulphites => 'סולפיטים';

  @override
  String get tag_light => 'קליל';

  @override
  String get tag_healthy => 'בריא';

  @override
  String get tag_vegetarian => 'צמחוני';

  @override
  String get tag_vegan => 'טבעוני';

  @override
  String get tag_sweet => 'מתוק';

  @override
  String get tag_hearty => 'משביע';

  @override
  String get tag_meat => 'בשר';

  @override
  String get tag_chicken => 'עוף';

  @override
  String get tag_fish => 'דג';

  @override
  String get tag_traditional => 'מסורתי';

  @override
  String get tag_spicy => 'חריף';

  @override
  String get soldOut => 'אזל';

  @override
  String onlyLeft(int n) {
    return 'נשארו רק $n!';
  }

  @override
  String available(int n) {
    return 'זמין $n';
  }

  @override
  String km(String n) {
    return '$n ק\"מ';
  }

  @override
  String reviewsCount(int n) {
    return '$n ביקורות';
  }

  @override
  String get pickFromKitchen => 'איסוף מהמטבח';

  @override
  String kitchenDelivers(String fee) {
    return 'המטבח שולח (+$fee)';
  }

  @override
  String get noDeliveryPickupOnly => 'איסוף בלבד (המטבח לא שולח)';

  @override
  String get whenLabel => 'מתי?';

  @override
  String get howLabel => 'איך לקבל?';

  @override
  String get quantity => 'כמות';

  @override
  String get noteLabel => 'הערה למטבח (לא חובה)';

  @override
  String get noteHint => 'לדוגמה: בלי בצל';

  @override
  String get deliveryAddressLabel => 'כתובת למשלוח';

  @override
  String get payOnPickup => 'תשלום במזומן או ב-Bit באיסוף';

  @override
  String orderCta(String total) {
    return 'הזמנה · $total';
  }

  @override
  String get addressPrivacyNote =>
      'הכתובת המדויקת תוצג רק אחרי שהמטבח יאשר את ההזמנה';

  @override
  String get ingredientsLabel => 'רכיבים';

  @override
  String allergensConfirmedBy(String cook) {
    return 'אושר על ידי $cook';
  }

  @override
  String get noKnownAllergens => 'אין אלרגנים ידועים לפי המטבח';

  @override
  String get allergyAdvice =>
      'אם יש לך אלרגיה חמורה, דברו עם המטבח לפני ההזמנה.';

  @override
  String get orderPlaced => 'ההזמנה נשלחה ✓';

  @override
  String orderTitle(int n) {
    return 'הזמנה #$n';
  }

  @override
  String get status_sent => 'נשלחה, ממתינה למטבח';

  @override
  String get status_accepted => 'המטבח אישר';

  @override
  String get status_rejected => 'המטבח דחה';

  @override
  String get status_ready => 'מוכנה לאיסוף';

  @override
  String get status_picked_up => 'נאספה';

  @override
  String get status_cancelled => 'בוטלה';

  @override
  String get pickupAddress => 'כתובת איסוף';

  @override
  String get cancelOrder => 'ביטול הזמנה';

  @override
  String get cancelOrderConfirm => 'לבטל את ההזמנה?';

  @override
  String get yes => 'כן';

  @override
  String get no => 'לא';

  @override
  String get noOrdersYet => 'עוד לא הזמנת כלום';

  @override
  String get orderRejectedInfo => 'המטבח דחה את ההזמנה. לא חויבת.';

  @override
  String forDay(String day) {
    return 'ליום $day';
  }

  @override
  String get deliveryFeeLine => 'משלוח';

  @override
  String get totalLine => 'סה\"כ';

  @override
  String get kitchenMenu => 'התפריט של המטבח';

  @override
  String get kitchenOrdersTab => 'הזמנות';

  @override
  String get kitchenMenuTab => 'תפריט';

  @override
  String get newOrders => 'הזמנות חדשות';

  @override
  String get inProgress => 'בהכנה';

  @override
  String get doneOrders => 'הסתיימו';

  @override
  String get noKitchenOrders => 'אין הזמנות כרגע. הזמנה חדשה תופיע כאן מיד.';

  @override
  String get accept => 'אישור';

  @override
  String get decline => 'דחייה';

  @override
  String get markReady => 'מוכן ✓';

  @override
  String get markPickedUp => 'הלקוח אסף';

  @override
  String get noShow => 'הלקוח לא הגיע';

  @override
  String get newOrderArrived => 'הגיעה הזמנה חדשה!';

  @override
  String orderStatusChanged(String status) {
    return 'ההזמנה שלך: $status';
  }

  @override
  String get declineConfirm => 'לדחות את ההזמנה? הכמות תחזור לתפריט.';

  @override
  String get cancelAcceptedConfirm =>
      'לבטל את ההזמנה? הלקוח יראה את הביטול, והכמות תחזור לתפריט.';

  @override
  String get noShowConfirm => 'לסמן שהלקוח לא הגיע? ההזמנה תבוטל.';

  @override
  String deliveryTo(String address) {
    return 'משלוח אל: $address';
  }

  @override
  String get pickupOrder => 'איסוף מהמטבח';

  @override
  String get expectedIncome => 'הכנסה צפויה';

  @override
  String get ordersToday => 'הזמנות היום';

  @override
  String get chat => 'צ\'אט';

  @override
  String get chatWithKitchen => 'לכתוב למטבח';

  @override
  String get chatWithCustomer => 'לכתוב ללקוח';

  @override
  String get chatPrivacy => 'מספרי הטלפון מוסתרים, השיחה רק בתוך לוקמה';

  @override
  String get typeMessage => 'כתבו הודעה...';

  @override
  String get noMessages => 'אין עדיין הודעות. התחילו שיחה';

  @override
  String get rateTitle => 'איך היה האוכל?';

  @override
  String get rateCommentHint => 'ספרו על החוויה (לא חובה)';

  @override
  String get submitReview => 'שליחת דירוג';

  @override
  String get thanksForReview => 'תודה על הדירוג!';

  @override
  String get yourReview => 'הדירוג שלך';

  @override
  String get recentReviews => 'מה הלקוחות אומרים';

  @override
  String get askLokma => 'לשאול את לוקמה';

  @override
  String get searchHint => 'לדוגמה: משהו קליל ובריא עד 40 שקל';

  @override
  String get searchThinking => 'לוקמה מחפשת במטבחים...';

  @override
  String get understoodTitle => 'הבנתי שמחפשים:';

  @override
  String get understoodNothing => 'לא זיהיתי פרטים, אז הנה מה שזמין.';

  @override
  String foundN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'מצאתי $n מנות',
      one: 'מצאתי מנה אחת',
    );
    return '$_temp0';
  }

  @override
  String get noResults => 'לא מצאתי משהו כזה. נסו להגדיל תקציב או להוריד תנאי.';

  @override
  String get basicSearch => 'חיפוש מהיר';

  @override
  String get searchExamples => 'כתבו כמו שמדברים עם חבר';

  @override
  String get exLight => 'משהו קליל ובריא עד 40 שקל';

  @override
  String get exHearty => 'משהו ביתי ומשביע';

  @override
  String get exSweet => 'מתוק בלי אגוזים';

  @override
  String get exVeg => 'צמחוני בלי גלוטן';

  @override
  String rPrice(String price) {
    return '✓ $price בתקציב';
  }

  @override
  String rWithout(String what) {
    return 'בלי $what';
  }

  @override
  String rTaste(String what) {
    return 'כי אהבת: $what';
  }

  @override
  String get rKitchenAgain => 'ממטבח שהזמנת ממנו';

  @override
  String get rTopRated => 'דירוג גבוה';

  @override
  String maxPrice(String price) {
    return 'עד $price';
  }

  @override
  String get forYou => 'במיוחד בשבילך';

  @override
  String get explainDish => 'תסביר לי על המנה';

  @override
  String get explainTitle => 'הסבר על המנה';

  @override
  String get explainDisclaimer =>
      'ה-AI עוזר בהסבר, אבל מידע האלרגנים הקובע הוא מה שהמטבח אישר.';

  @override
  String explainFallback(String dish, String kitchen, String ingredients) {
    return '$dish מ$kitchen. $ingredients';
  }

  @override
  String explainIngredients(String list) {
    return 'רכיבים: $list.';
  }

  @override
  String get aiDrafting => 'כותב...';

  @override
  String get aiDraftDone => 'הכנתי תיאור והצעה. בדקי ושני כרצונך.';

  @override
  String get aiDraftNeedName => 'קודם כתבי את שם המנה';

  @override
  String suggestedPrice(String low, String high) {
    return 'מחיר מוצע: $low–$high';
  }

  @override
  String marketPrice(String price) {
    return 'מנות דומות באזור נמכרות בערך ב-$price';
  }

  @override
  String get aiAllergenNote => 'ה-AI הציע אלרגנים. בדקי ואשרי בעצמך.';

  @override
  String get replaceDescription => 'להחליף את התיאור הקיים?';

  @override
  String get replace => 'להחליף';

  @override
  String get forecastTab => 'תחזית';

  @override
  String forecastTitle(String day) {
    return 'מה להכין ל$day?';
  }

  @override
  String get forecastEmpty =>
      'אין עדיין מספיק מכירות לתחזית. אחרי כמה ימי מכירה יופיעו כאן הצעות.';

  @override
  String cookN(int n) {
    return 'להכין $n מנות';
  }

  @override
  String forecastBasisWeekday(String n) {
    return 'באותו יום בשבועות הקודמים מכרת בממוצע $n';
  }

  @override
  String forecastBasisOverall(String n) {
    return 'בממוצע את מוכרת $n ביום';
  }

  @override
  String leftoverAvg(String n) {
    return 'נשארות בממוצע $n מנות';
  }

  @override
  String get confidenceLow => 'הערכה ראשונית';

  @override
  String get applySuggestion => 'לאמץ';

  @override
  String get applied => 'בוצע ✓';

  @override
  String get forecastHonest => 'התחזית משתפרת ככל שיש יותר הזמנות.';

  @override
  String get reportProblem => 'דיווח על בעיה';

  @override
  String get reportTitle => 'מה הבעיה?';

  @override
  String get reportDetails => 'ספרו לנו עוד (לא חובה)';

  @override
  String get reportSend => 'שליחת דיווח';

  @override
  String get reportSent => 'הדיווח התקבל, צוות לוקמה יטפל בו';

  @override
  String get reason_food_quality => 'איכות האוכל';

  @override
  String get reason_allergy => 'אלרגיה או רכיב שלא צוין';

  @override
  String get reason_no_show => 'מישהו לא הגיע';

  @override
  String get reason_late => 'איחור';

  @override
  String get reason_behaviour => 'התנהגות לא הולמת';

  @override
  String get reason_hygiene => 'ניקיון';

  @override
  String get reason_other => 'משהו אחר';

  @override
  String get adminPanel => 'ניהול';

  @override
  String get adminOverview => 'סקירה';

  @override
  String get adminKitchens => 'מטבחים';

  @override
  String get adminReports => 'דיווחים';

  @override
  String get adminStatements => 'דוח חודשי';

  @override
  String get statPending => 'ממתינים לאישור';

  @override
  String get statApproved => 'מטבחים פעילים';

  @override
  String get statOrdersToday => 'הזמנות היום';

  @override
  String get statOpenOrders => 'הזמנות פתוחות';

  @override
  String get statOpenReports => 'דיווחים פתוחים';

  @override
  String get statCustomers => 'לקוחות שהזמינו';

  @override
  String get approve => 'אישור';

  @override
  String get suspend => 'השעיה';

  @override
  String get reactivate => 'הפעלה מחדש';

  @override
  String get kitchenStatusPending => 'ממתין';

  @override
  String get kitchenStatusApproved => 'פעיל';

  @override
  String get kitchenStatusSuspended => 'מושעה';

  @override
  String get suspendConfirm => 'להשעות את המטבח? המנות שלו ייעלמו מהלקוחות.';

  @override
  String get privateAddress => 'כתובת (פרטי)';

  @override
  String get noReports => 'אין דיווחים פתוחים';

  @override
  String get resolve => 'טופל';

  @override
  String get resolveNote => 'הערה (לא חובה)';

  @override
  String get resolved => 'טופל';

  @override
  String get showResolved => 'להציג גם שטופלו';

  @override
  String orderRef(int n) {
    return 'הזמנה #$n';
  }

  @override
  String get month => 'חודש';

  @override
  String get feeRate => 'שיעור עמלה %';

  @override
  String get completedOrders => 'הזמנות שהושלמו';

  @override
  String get gross => 'מכירות';

  @override
  String get fee => 'עמלה';

  @override
  String get declinedShort => 'נדחו';

  @override
  String get noShowsShort => 'לא הגיעו';

  @override
  String get totals => 'סה\"כ';

  @override
  String get noStatement => 'אין הזמנות בחודש הזה';

  @override
  String get adminOnly => 'הדף הזה למנהלים בלבד';

  @override
  String get deleteAccount => 'מחיקת החשבון';

  @override
  String get deleteAccountTitle => 'למחוק את החשבון לצמיתות?';

  @override
  String get deleteAccountBody =>
      'השם, המספר, ההודעות והמטבח שלך (אם יש) יימחקו. הזמנות ישנות יישארו ברישומים בלי שום פרט מזהה. אין דרך חזרה.';

  @override
  String get deleteAccountConfirm => 'כן, למחוק';

  @override
  String get accountDeleted => 'החשבון נמחק. כל טוב';

  @override
  String get errOpenOrders =>
      'יש הזמנות פתוחות. סיימו או בטלו אותן לפני מחיקת החשבון.';

  @override
  String get tabAsk => 'שאל AI';

  @override
  String get homeAskTitle => 'שאל את ה-AI מה לאכול';

  @override
  String avoidChip(String list) {
    return 'ה-AI נמנע מ: $list';
  }

  @override
  String get avoidChipNone => 'לא הגדרת ממה להימנע';

  @override
  String get edit => 'עריכה';

  @override
  String get allFilter => 'הכל';

  @override
  String get aiPicks => 'ה-AI בחר לך את אלה';

  @override
  String aiPicksSub(String list) {
    return 'לפי הטעם שלך, בלי $list.';
  }

  @override
  String get aiPicksSubNone => 'לפי ההזמנות והטעם שלך';

  @override
  String flagSafe(String list) {
    return 'AI: בטוח בשבילך, בלי $list';
  }

  @override
  String flagHas(String list) {
    return 'AI: יש בו $list, שאתה נמנע ממנו';
  }

  @override
  String get avoidNuts => 'אגוזים ובוטנים';

  @override
  String get avoidMore => 'אלרגיות פחות נפוצות';

  @override
  String get avoidLess => 'להסתיר את הפחות נפוצות';

  @override
  String get avoidTitle => 'ממה ה-AI נמנע בשבילך';

  @override
  String get avoidBody =>
      'ה-AI בודק כל תפריט, תשובה והזמנה מול הרשימה הזו. רק אתה רואה אותה.';

  @override
  String get avoidGuest => 'התחבר כדי לשמור ממה אתה נמנע.';

  @override
  String dishWarn(String list) {
    return 'במנה הזו יש $list, שאתה נמנע ממנו. כדאי לשאול את המבשלת לפני ההזמנה.';
  }

  @override
  String dishSafe(String list) {
    return 'ה-AI בדק את המנה: אין בה $list.';
  }

  @override
  String get listJoin => ' ו';

  @override
  String get cooksMenuToday => 'התפריט של היום בסביבה';

  @override
  String get orderAiSent => 'ההזמנה הגיעה למטבח';

  @override
  String get kitchenBadge => 'מבשל/ת';

  @override
  String get aiHelper => 'עוזר ה-AI';

  @override
  String askSub(String list) {
    return 'כל תשובה נבדקת מול: $list.';
  }

  @override
  String askHidden(int n, String list) {
    return 'הסתרתי $n מנות עם $list, כי אתה נמנע מזה.';
  }

  @override
  String get cartTitle => 'הסל שלך';

  @override
  String get viewCart => 'לסל';

  @override
  String cartItems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n מנות',
      one: 'מנה אחת',
    );
    return '$_temp0';
  }

  @override
  String get cartEmpty => 'הסל ריק.';

  @override
  String addToCart(String total) {
    return 'הוסף לסל · $total';
  }

  @override
  String addedToCart(String name) {
    return '$name נוסף לסל';
  }

  @override
  String get newCartTitle => 'להתחיל סל חדש?';

  @override
  String newCartBody(String kitchen) {
    return 'בסל שלך יש אוכל מ$kitchen ליום אחר או ממטבח אחר. כל הזמנה היא ממטבח אחד וליום אחד. לרוקן את הסל ולהוסיף את המנה הזו?';
  }

  @override
  String get newCartYes => 'כן, סל חדש';

  @override
  String get cartFull => 'בסל יש 20 פריטים, זה המקסימום להזמנה.';

  @override
  String cartWarn(String names, String list) {
    return '$names: יש בו $list, שאתה נמנע ממנו.';
  }

  @override
  String get removeIt => 'להסיר מהסל';

  @override
  String cartSafe(String list) {
    return 'ה-AI בדק את הסל: אין $list.';
  }

  @override
  String get cartSafeNone => 'ה-AI בדק את הסל. אין במה להיזהר.';

  @override
  String get subtotalLine => 'אוכל';

  @override
  String cartFrom(String kitchen, String day) {
    return 'מ$kitchen · $day';
  }

  @override
  String get oneLess => 'אחד פחות';

  @override
  String get oneMore => 'עוד אחד';

  @override
  String get photoTip =>
      'מנות עם תמונה אמיתית מוזמנות יותר. צלמי את המנה באור יום ומלמעלה.';

  @override
  String get noPhotoYet => 'אין תמונה: הוסיפי תמונה';

  @override
  String get nearbyKitchens => 'מטבחים קרובים אליך';

  @override
  String kmAway(String km) {
    return '$km ק״מ';
  }

  @override
  String noKitchensInRadius(String km) {
    return 'אין מטבחים פתוחים כרגע ברדיוס $km ק״מ.';
  }

  @override
  String widenRadius(String km) {
    return 'הרחבה ל־$km ק״מ';
  }

  @override
  String get chooseTown => 'בחירת יישוב';

  @override
  String get townUnknownHint => 'בחרו יישוב כדי למיין מטבחים לפי מרחק.';

  @override
  String dishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count מנות',
      one: 'מנה אחת',
    );
    return '$_temp0';
  }

  @override
  String upToPrice(String price) {
    return 'עד $price';
  }

  @override
  String get kitchenNotTakingOrders => 'המטבח לא מקבל הזמנות כרגע.';

  @override
  String get kitchenUnavailable => 'המטבח לא קיים או לא זמין.';

  @override
  String get menuTitle => 'תפריט';

  @override
  String get noDishesThisDay => 'אין מנות ביום הזה.';

  @override
  String get reviewsTitle => 'ביקורות';

  @override
  String get noReviewsYet => 'אין עדיין ביקורות.';

  @override
  String get orderAgain => 'הזמנה חוזרת';

  @override
  String reorderUnavailable(String names) {
    return 'לא זמין היום: $names';
  }

  @override
  String get reorderNothing => 'אף מנה מההזמנה הזו לא זמינה היום.';

  @override
  String get smartSearchFallback =>
      'חיפוש חכם לא זמין כרגע, מוצגות תוצאות רגילות.';

  @override
  String get continueAsGuest => 'המשך כאורח';

  @override
  String otpWrongLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'הקוד שגוי, נותרו $count ניסיונות',
      one: 'הקוד שגוי, נותר ניסיון אחד',
    );
    return '$_temp0';
  }

  @override
  String get otpLocked => 'יותר מדי ניסיונות. בקשו קוד חדש בעוד כמה דקות.';

  @override
  String get otpTooSoon => 'חכו רגע לפני שמבקשים קוד חדש';

  @override
  String resendIn(int seconds) {
    return 'שליחה חוזרת בעוד $seconds שנ׳';
  }

  @override
  String get devAccountsTitle => 'חשבונות לבדיקה (רק בסביבה מקומית)';

  @override
  String get loginAsSeller => 'כניסה כמוכר';

  @override
  String get loginAsShopper => 'כניסה כקונה';
}
