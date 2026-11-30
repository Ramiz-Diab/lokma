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
  String get loginSubtitle => 'رح نبعتلك كود برسالة SMS';

  @override
  String get phoneLabel => 'رقم التلفون';

  @override
  String get phoneHint => '050-1234567';

  @override
  String get phoneInvalid => 'الرقم مش صحيح. اكتب رقم إسرائيلي زي 050-1234567';

  @override
  String get sendCode => 'ابعتلي الكود';

  @override
  String get otpTitle => 'اكتب الكود';

  @override
  String otpSubtitle(String phone) {
    return 'بعتنا كود من 6 أرقام على $phone';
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
  String get changeNumber => 'غيّر الرقم';

  @override
  String get onboardingTitle => 'أهلاً فيك بلُقمة 👋';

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
      'التطبيق مش موصول بالسيرفر. شغّله مع SUPABASE_URL وSUPABASE_ANON_KEY';
}
