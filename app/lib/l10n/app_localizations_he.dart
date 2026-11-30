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
  String get loginSubtitle => 'נשלח לך קוד ב-SMS';

  @override
  String get phoneLabel => 'מספר טלפון';

  @override
  String get phoneHint => '050-1234567';

  @override
  String get phoneInvalid => 'המספר לא תקין. הקלד מספר ישראלי כמו 050-1234567';

  @override
  String get sendCode => 'שלחו לי קוד';

  @override
  String get otpTitle => 'הקלד את הקוד';

  @override
  String otpSubtitle(String phone) {
    return 'שלחנו קוד בן 6 ספרות אל $phone';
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
  String get changeNumber => 'שינוי מספר';

  @override
  String get onboardingTitle => 'ברוכים הבאים ללוקמה 👋';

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
      'האפליקציה לא מחוברת לשרת. הריצו עם SUPABASE_URL ו-SUPABASE_ANON_KEY';
}
