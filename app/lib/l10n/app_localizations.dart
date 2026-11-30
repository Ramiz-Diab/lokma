import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('he'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'لُقمة'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In ar, this message translates to:
  /// **'أكل بيتي طازة من مطابخ حواليك'**
  String get tagline;

  /// No description provided for @aiBadge.
  ///
  /// In ar, this message translates to:
  /// **'AI'**
  String get aiBadge;

  /// No description provided for @continueLabel.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get continueLabel;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'جرّب مرة تانية'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'لحظة...'**
  String get loading;

  /// No description provided for @loginTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'رح نبعتلك كود برسالة SMS'**
  String get loginSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم التلفون'**
  String get phoneLabel;

  /// No description provided for @phoneHint.
  ///
  /// In ar, this message translates to:
  /// **'050-1234567'**
  String get phoneHint;

  /// No description provided for @phoneInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الرقم مش صحيح. اكتب رقم إسرائيلي زي 050-1234567'**
  String get phoneInvalid;

  /// No description provided for @sendCode.
  ///
  /// In ar, this message translates to:
  /// **'ابعتلي الكود'**
  String get sendCode;

  /// No description provided for @otpTitle.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الكود'**
  String get otpTitle;

  /// No description provided for @otpSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'بعتنا كود من 6 أرقام على {phone}'**
  String otpSubtitle(String phone);

  /// No description provided for @otpLabel.
  ///
  /// In ar, this message translates to:
  /// **'الكود'**
  String get otpLabel;

  /// No description provided for @verify.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get verify;

  /// No description provided for @otpInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الكود غلط أو انتهت صلاحيته'**
  String get otpInvalid;

  /// No description provided for @resendCode.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الكود من جديد'**
  String get resendCode;

  /// No description provided for @changeNumber.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الرقم'**
  String get changeNumber;

  /// No description provided for @onboardingTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً فيك بلُقمة 👋'**
  String get onboardingTitle;

  /// No description provided for @nameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسمك'**
  String get nameLabel;

  /// No description provided for @nameHint.
  ///
  /// In ar, this message translates to:
  /// **'الاسم اللي بيشوفه المطبخ مع طلبك'**
  String get nameHint;

  /// No description provided for @townLabel.
  ///
  /// In ar, this message translates to:
  /// **'بلدك'**
  String get townLabel;

  /// No description provided for @nameRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك'**
  String get nameRequired;

  /// No description provided for @tabHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tabHome;

  /// No description provided for @tabOrders.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get tabOrders;

  /// No description provided for @tabKitchen.
  ///
  /// In ar, this message translates to:
  /// **'مطبخي'**
  String get tabKitchen;

  /// No description provided for @tabAccount.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get tabAccount;

  /// No description provided for @browseAsGuest.
  ///
  /// In ar, this message translates to:
  /// **'تصفّح بدون تسجيل'**
  String get browseAsGuest;

  /// No description provided for @signIn.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل دخول'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل خروج'**
  String get signOut;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get comingSoon;

  /// No description provided for @homeSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'شو نفسك تاكل اليوم؟ اكتب بكلماتك...'**
  String get homeSearchHint;

  /// No description provided for @todayMenu.
  ///
  /// In ar, this message translates to:
  /// **'منيو اليوم من حواليك'**
  String get todayMenu;

  /// No description provided for @noDishesYet.
  ///
  /// In ar, this message translates to:
  /// **'لسا ما في أطباق منشورة بمنطقتك'**
  String get noDishesYet;

  /// No description provided for @startKitchenTitle.
  ///
  /// In ar, this message translates to:
  /// **'بتطبخي وبدك تبيعي؟'**
  String get startKitchenTitle;

  /// No description provided for @startKitchenBody.
  ///
  /// In ar, this message translates to:
  /// **'افتحي مطبخك على لُقمة، والـAI بيساعدك بالوصف والسعر والكميات.'**
  String get startKitchenBody;

  /// No description provided for @startKitchenCta.
  ///
  /// In ar, this message translates to:
  /// **'افتحي مطبخك'**
  String get startKitchenCta;

  /// No description provided for @loginRequired.
  ///
  /// In ar, this message translates to:
  /// **'لازم تسجّل دخول أول'**
  String get loginRequired;

  /// No description provided for @errGeneric.
  ///
  /// In ar, this message translates to:
  /// **'صار خطأ. جرّب كمان شوي'**
  String get errGeneric;

  /// No description provided for @errNetwork.
  ///
  /// In ar, this message translates to:
  /// **'في مشكلة بالإنترنت'**
  String get errNetwork;

  /// No description provided for @errSoldOut.
  ///
  /// In ar, this message translates to:
  /// **'خلصت الكمية من هالطبق'**
  String get errSoldOut;

  /// No description provided for @errKitchenUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'هالمطبخ مش متاح هلّق'**
  String get errKitchenUnavailable;

  /// No description provided for @errDishUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'هالطبق مش متاح هلّق'**
  String get errDishUnavailable;

  /// No description provided for @errBadDay.
  ///
  /// In ar, this message translates to:
  /// **'ما بتقدر تطلب لهاليوم'**
  String get errBadDay;

  /// No description provided for @errNoDelivery.
  ///
  /// In ar, this message translates to:
  /// **'هالمطبخ ما بيوصّل'**
  String get errNoDelivery;

  /// No description provided for @errAddressRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عنوان التوصيل'**
  String get errAddressRequired;

  /// No description provided for @errOwnKitchen.
  ///
  /// In ar, this message translates to:
  /// **'ما بتقدر تطلب من مطبخك'**
  String get errOwnKitchen;

  /// No description provided for @errForbidden.
  ///
  /// In ar, this message translates to:
  /// **'ما عندك صلاحية لهالعملية'**
  String get errForbidden;

  /// No description provided for @errBadTransition.
  ///
  /// In ar, this message translates to:
  /// **'ما بتقدر تغيّر حالة الطلب هيك'**
  String get errBadTransition;

  /// No description provided for @errBelowSold.
  ///
  /// In ar, this message translates to:
  /// **'ما بتقدري تنزّلي الكمية تحت اللي انباع ({sold})'**
  String errBelowSold(String sold);

  /// No description provided for @errConfig.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق مش موصول بالسيرفر. شغّله مع SUPABASE_URL وSUPABASE_ANON_KEY'**
  String get errConfig;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'he':
      return AppLocalizationsHe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
