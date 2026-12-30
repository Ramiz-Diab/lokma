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
  /// **'رح نبعتلك كود على الإيميل'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In ar, this message translates to:
  /// **'name@gmail.com'**
  String get emailHint;

  /// No description provided for @emailInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل مش صحيح. اكتب إيميل زي name@gmail.com'**
  String get emailInvalid;

  /// No description provided for @orWord.
  ///
  /// In ar, this message translates to:
  /// **'أو'**
  String get orWord;

  /// No description provided for @continueWithGoogle.
  ///
  /// In ar, this message translates to:
  /// **'كمّل مع Google'**
  String get continueWithGoogle;

  /// No description provided for @changeEmail.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الإيميل'**
  String get changeEmail;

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
  /// **'بعتنا كود من 6 أرقام على {email}. إذا مش لاقيه، شوف بالـ Spam.'**
  String otpSubtitle(String email);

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

  /// No description provided for @onboardingTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً فيك بلُقمة'**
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
  /// **'التطبيق مش موصول بـ Firebase. شغّله مع env.json (شوف README)'**
  String get errConfig;

  /// No description provided for @kitchenSetupTitle.
  ///
  /// In ar, this message translates to:
  /// **'افتحي مطبخك'**
  String get kitchenSetupTitle;

  /// No description provided for @kitchenEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'معلومات المطبخ'**
  String get kitchenEditTitle;

  /// No description provided for @kitchenName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المطبخ'**
  String get kitchenName;

  /// No description provided for @kitchenNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: مطبخ أم سليم'**
  String get kitchenNameHint;

  /// No description provided for @kitchenBio.
  ///
  /// In ar, this message translates to:
  /// **'كلمتين عنك وعن أكلك'**
  String get kitchenBio;

  /// No description provided for @kitchenAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان الدقيق للاستلام'**
  String get kitchenAddress;

  /// No description provided for @kitchenAddressNote.
  ///
  /// In ar, this message translates to:
  /// **'العنوان ما بيبين لحدا إلا للزبون اللي قبلتي طلبه'**
  String get kitchenAddressNote;

  /// No description provided for @pickupNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات للاستلام (اختياري)'**
  String get pickupNotes;

  /// No description provided for @pickupNotesHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: الطابق التاني، دقّي الجرس'**
  String get pickupNotesHint;

  /// No description provided for @delivers.
  ///
  /// In ar, this message translates to:
  /// **'بوصّل للزباين'**
  String get delivers;

  /// No description provided for @deliveryFee.
  ///
  /// In ar, this message translates to:
  /// **'سعر التوصيل'**
  String get deliveryFee;

  /// No description provided for @kitchenPending.
  ///
  /// In ar, this message translates to:
  /// **'مطبخك بانتظار موافقة فريق لُقمة. فيكي تجهّزي المنيو من هلّق.'**
  String get kitchenPending;

  /// No description provided for @kitchenSuspended.
  ///
  /// In ar, this message translates to:
  /// **'مطبخك موقوف مؤقتاً. احكي معنا.'**
  String get kitchenSuspended;

  /// No description provided for @kitchenApproved.
  ///
  /// In ar, this message translates to:
  /// **'مطبخك مفتوح للزباين ✓'**
  String get kitchenApproved;

  /// No description provided for @fieldRequired.
  ///
  /// In ar, this message translates to:
  /// **'هالخانة مطلوبة'**
  String get fieldRequired;

  /// No description provided for @myDishes.
  ///
  /// In ar, this message translates to:
  /// **'أطباقي'**
  String get myDishes;

  /// No description provided for @addDish.
  ///
  /// In ar, this message translates to:
  /// **'طبق جديد'**
  String get addDish;

  /// No description provided for @editDish.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الطبق'**
  String get editDish;

  /// No description provided for @noDishes.
  ///
  /// In ar, this message translates to:
  /// **'لسا ما زدتي أطباق. ابلشي بأول طبق!'**
  String get noDishes;

  /// No description provided for @dishName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الطبق'**
  String get dishName;

  /// No description provided for @dishNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: مقلوبة بالجاج'**
  String get dishNameHint;

  /// No description provided for @dishIngredients.
  ///
  /// In ar, this message translates to:
  /// **'المكوّنات'**
  String get dishIngredients;

  /// No description provided for @dishIngredientsHint.
  ///
  /// In ar, this message translates to:
  /// **'رز، جاج، باذنجان، لوز...'**
  String get dishIngredientsHint;

  /// No description provided for @dishDescription.
  ///
  /// In ar, this message translates to:
  /// **'وصف الطبق'**
  String get dishDescription;

  /// No description provided for @price.
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get price;

  /// No description provided for @priceInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتبي سعر بين 1 و1000 ₪'**
  String get priceInvalid;

  /// No description provided for @tags.
  ///
  /// In ar, this message translates to:
  /// **'شو بيوصفه؟'**
  String get tags;

  /// No description provided for @allergensTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسببات الحساسية'**
  String get allergensTitle;

  /// No description provided for @allergensHelp.
  ///
  /// In ar, this message translates to:
  /// **'اختاري كل إشي موجود بالطبق. هاي المعلومة بيعتمد عليها ناس عندهم حساسية.'**
  String get allergensHelp;

  /// No description provided for @allergensConfirm.
  ///
  /// In ar, this message translates to:
  /// **'أكّدت إنه قائمة الحساسية صحيحة وكاملة لهالطبق'**
  String get allergensConfirm;

  /// No description provided for @allergensMustConfirm.
  ///
  /// In ar, this message translates to:
  /// **'لازم تأكّدي مسببات الحساسية قبل ما الطبق يبين'**
  String get allergensMustConfirm;

  /// No description provided for @allergensNotConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'الحساسية مش مؤكّدة · الطبق مخفي'**
  String get allergensNotConfirmed;

  /// No description provided for @dishHidden.
  ///
  /// In ar, this message translates to:
  /// **'مخفي'**
  String get dishHidden;

  /// No description provided for @dishActive.
  ///
  /// In ar, this message translates to:
  /// **'ظاهر بالمنيو'**
  String get dishActive;

  /// No description provided for @addPhoto.
  ///
  /// In ar, this message translates to:
  /// **'زيدي صورة'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In ar, this message translates to:
  /// **'غيّري الصورة'**
  String get changePhoto;

  /// No description provided for @deleteDish.
  ///
  /// In ar, this message translates to:
  /// **'احذفي الطبق'**
  String get deleteDish;

  /// No description provided for @deleteDishConfirm.
  ///
  /// In ar, this message translates to:
  /// **'أكيد بدك تحذفي هالطبق؟'**
  String get deleteDishConfirm;

  /// No description provided for @dishHiddenInstead.
  ///
  /// In ar, this message translates to:
  /// **'الطبق انطلب قبل، فخفيناه من المنيو بدل ما ينحذف.'**
  String get dishHiddenInstead;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @aiWriteForMe.
  ///
  /// In ar, this message translates to:
  /// **'اكتبلي وصف واقترح سعر'**
  String get aiWriteForMe;

  /// No description provided for @portionsFor.
  ///
  /// In ar, this message translates to:
  /// **'الصحون ليوم'**
  String get portionsFor;

  /// No description provided for @portionsLeft.
  ///
  /// In ar, this message translates to:
  /// **'ضل {left} من {total}'**
  String portionsLeft(int left, int total);

  /// No description provided for @notCooking.
  ///
  /// In ar, this message translates to:
  /// **'مش طابخة'**
  String get notCooking;

  /// No description provided for @setPortions.
  ///
  /// In ar, this message translates to:
  /// **'كم صحن؟'**
  String get setPortions;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In ar, this message translates to:
  /// **'بكرة'**
  String get tomorrow;

  /// No description provided for @saved.
  ///
  /// In ar, this message translates to:
  /// **'انحفظ ✓'**
  String get saved;

  /// No description provided for @allergen_gluten.
  ///
  /// In ar, this message translates to:
  /// **'غلوتين (قمح)'**
  String get allergen_gluten;

  /// No description provided for @allergen_dairy.
  ///
  /// In ar, this message translates to:
  /// **'حليب ومشتقاته'**
  String get allergen_dairy;

  /// No description provided for @allergen_eggs.
  ///
  /// In ar, this message translates to:
  /// **'بيض'**
  String get allergen_eggs;

  /// No description provided for @allergen_fish.
  ///
  /// In ar, this message translates to:
  /// **'سمك'**
  String get allergen_fish;

  /// No description provided for @allergen_shellfish.
  ///
  /// In ar, this message translates to:
  /// **'مأكولات بحرية'**
  String get allergen_shellfish;

  /// No description provided for @allergen_peanuts.
  ///
  /// In ar, this message translates to:
  /// **'فول سوداني'**
  String get allergen_peanuts;

  /// No description provided for @allergen_treeNuts.
  ///
  /// In ar, this message translates to:
  /// **'مكسرات'**
  String get allergen_treeNuts;

  /// No description provided for @allergen_soy.
  ///
  /// In ar, this message translates to:
  /// **'صويا'**
  String get allergen_soy;

  /// No description provided for @allergen_sesame.
  ///
  /// In ar, this message translates to:
  /// **'سمسم/طحينة'**
  String get allergen_sesame;

  /// No description provided for @allergen_celery.
  ///
  /// In ar, this message translates to:
  /// **'كرفس'**
  String get allergen_celery;

  /// No description provided for @allergen_mustard.
  ///
  /// In ar, this message translates to:
  /// **'خردل'**
  String get allergen_mustard;

  /// No description provided for @allergen_sulphites.
  ///
  /// In ar, this message translates to:
  /// **'كبريتيت'**
  String get allergen_sulphites;

  /// No description provided for @tag_light.
  ///
  /// In ar, this message translates to:
  /// **'خفيف'**
  String get tag_light;

  /// No description provided for @tag_healthy.
  ///
  /// In ar, this message translates to:
  /// **'صحي'**
  String get tag_healthy;

  /// No description provided for @tag_vegetarian.
  ///
  /// In ar, this message translates to:
  /// **'نباتي'**
  String get tag_vegetarian;

  /// No description provided for @tag_vegan.
  ///
  /// In ar, this message translates to:
  /// **'نباتي صرف'**
  String get tag_vegan;

  /// No description provided for @tag_sweet.
  ///
  /// In ar, this message translates to:
  /// **'حلو'**
  String get tag_sweet;

  /// No description provided for @tag_hearty.
  ///
  /// In ar, this message translates to:
  /// **'مشبع'**
  String get tag_hearty;

  /// No description provided for @tag_meat.
  ///
  /// In ar, this message translates to:
  /// **'لحمة'**
  String get tag_meat;

  /// No description provided for @tag_chicken.
  ///
  /// In ar, this message translates to:
  /// **'جاج'**
  String get tag_chicken;

  /// No description provided for @tag_fish.
  ///
  /// In ar, this message translates to:
  /// **'سمك'**
  String get tag_fish;

  /// No description provided for @tag_traditional.
  ///
  /// In ar, this message translates to:
  /// **'أكلة بلدية'**
  String get tag_traditional;

  /// No description provided for @tag_spicy.
  ///
  /// In ar, this message translates to:
  /// **'حرّاق'**
  String get tag_spicy;

  /// No description provided for @soldOut.
  ///
  /// In ar, this message translates to:
  /// **'خلص'**
  String get soldOut;

  /// No description provided for @onlyLeft.
  ///
  /// In ar, this message translates to:
  /// **'ضل {n} بس!'**
  String onlyLeft(int n);

  /// No description provided for @available.
  ///
  /// In ar, this message translates to:
  /// **'متوفّر {n}'**
  String available(int n);

  /// No description provided for @km.
  ///
  /// In ar, this message translates to:
  /// **'{n} كم'**
  String km(String n);

  /// No description provided for @reviewsCount.
  ///
  /// In ar, this message translates to:
  /// **'{n} تقييم'**
  String reviewsCount(int n);

  /// No description provided for @pickFromKitchen.
  ///
  /// In ar, this message translates to:
  /// **'استلام من المطبخ'**
  String get pickFromKitchen;

  /// No description provided for @kitchenDelivers.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ بيوصّل (+{fee})'**
  String kitchenDelivers(String fee);

  /// No description provided for @noDeliveryPickupOnly.
  ///
  /// In ar, this message translates to:
  /// **'استلام بس (هالمطبخ ما بيوصّل)'**
  String get noDeliveryPickupOnly;

  /// No description provided for @whenLabel.
  ///
  /// In ar, this message translates to:
  /// **'إمتى بدك ياه؟'**
  String get whenLabel;

  /// No description provided for @howLabel.
  ///
  /// In ar, this message translates to:
  /// **'كيف بتستلم؟'**
  String get howLabel;

  /// No description provided for @quantity.
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get quantity;

  /// No description provided for @noteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة للمطبخ (اختياري)'**
  String get noteLabel;

  /// No description provided for @noteHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: بدون بصل'**
  String get noteHint;

  /// No description provided for @deliveryAddressLabel.
  ///
  /// In ar, this message translates to:
  /// **'عنوان التوصيل'**
  String get deliveryAddressLabel;

  /// No description provided for @payOnPickup.
  ///
  /// In ar, this message translates to:
  /// **'الدفع كاش أو Bit وقت الاستلام'**
  String get payOnPickup;

  /// No description provided for @orderCta.
  ///
  /// In ar, this message translates to:
  /// **'اطلب · {total}'**
  String orderCta(String total);

  /// No description provided for @addressPrivacyNote.
  ///
  /// In ar, this message translates to:
  /// **'العنوان الدقيق بيبين بس بعد ما المطبخ يقبل طلبك'**
  String get addressPrivacyNote;

  /// No description provided for @ingredientsLabel.
  ///
  /// In ar, this message translates to:
  /// **'المكوّنات'**
  String get ingredientsLabel;

  /// No description provided for @allergensConfirmedBy.
  ///
  /// In ar, this message translates to:
  /// **'أكّدتها {cook} بنفسها'**
  String allergensConfirmedBy(String cook);

  /// No description provided for @noKnownAllergens.
  ///
  /// In ar, this message translates to:
  /// **'ما فيه مسببات حساسية معروفة حسب المطبخ'**
  String get noKnownAllergens;

  /// No description provided for @allergyAdvice.
  ///
  /// In ar, this message translates to:
  /// **'إذا عندك حساسية شديدة، احكي مع المطبخ قبل ما تطلب.'**
  String get allergyAdvice;

  /// No description provided for @orderPlaced.
  ///
  /// In ar, this message translates to:
  /// **'انبعت طلبك ✓'**
  String get orderPlaced;

  /// No description provided for @orderTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب #{n}'**
  String orderTitle(int n);

  /// No description provided for @status_sent.
  ///
  /// In ar, this message translates to:
  /// **'انبعت، بستنّى المطبخ'**
  String get status_sent;

  /// No description provided for @status_accepted.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ قبل الطلب'**
  String get status_accepted;

  /// No description provided for @status_rejected.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ اعتذر'**
  String get status_rejected;

  /// No description provided for @status_ready.
  ///
  /// In ar, this message translates to:
  /// **'جاهز للاستلام'**
  String get status_ready;

  /// No description provided for @status_picked_up.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام'**
  String get status_picked_up;

  /// No description provided for @status_cancelled.
  ///
  /// In ar, this message translates to:
  /// **'انلغى'**
  String get status_cancelled;

  /// No description provided for @pickupAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوان الاستلام'**
  String get pickupAddress;

  /// No description provided for @cancelOrder.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الطلب'**
  String get cancelOrder;

  /// No description provided for @cancelOrderConfirm.
  ///
  /// In ar, this message translates to:
  /// **'أكيد بدك تلغي الطلب؟'**
  String get cancelOrderConfirm;

  /// No description provided for @yes.
  ///
  /// In ar, this message translates to:
  /// **'آه'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In ar, this message translates to:
  /// **'لأ'**
  String get no;

  /// No description provided for @noOrdersYet.
  ///
  /// In ar, this message translates to:
  /// **'لسا ما طلبت إشي'**
  String get noOrdersYet;

  /// No description provided for @orderRejectedInfo.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ اعتذر عن هالطلب. ما انخصم منك إشي.'**
  String get orderRejectedInfo;

  /// No description provided for @forDay.
  ///
  /// In ar, this message translates to:
  /// **'ليوم {day}'**
  String forDay(String day);

  /// No description provided for @deliveryFeeLine.
  ///
  /// In ar, this message translates to:
  /// **'توصيل'**
  String get deliveryFeeLine;

  /// No description provided for @totalLine.
  ///
  /// In ar, this message translates to:
  /// **'المجموع'**
  String get totalLine;

  /// No description provided for @kitchenMenu.
  ///
  /// In ar, this message translates to:
  /// **'منيو المطبخ'**
  String get kitchenMenu;

  /// No description provided for @kitchenOrdersTab.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات'**
  String get kitchenOrdersTab;

  /// No description provided for @kitchenMenuTab.
  ///
  /// In ar, this message translates to:
  /// **'المنيو'**
  String get kitchenMenuTab;

  /// No description provided for @newOrders.
  ///
  /// In ar, this message translates to:
  /// **'طلبات جديدة'**
  String get newOrders;

  /// No description provided for @inProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد التحضير'**
  String get inProgress;

  /// No description provided for @doneOrders.
  ///
  /// In ar, this message translates to:
  /// **'خلصت'**
  String get doneOrders;

  /// No description provided for @noKitchenOrders.
  ///
  /// In ar, this message translates to:
  /// **'ما في طلبات لهلّق. أول ما يجي طلب رح يبين هون فوراً.'**
  String get noKitchenOrders;

  /// No description provided for @accept.
  ///
  /// In ar, this message translates to:
  /// **'قبول'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In ar, this message translates to:
  /// **'اعتذار'**
  String get decline;

  /// No description provided for @markReady.
  ///
  /// In ar, this message translates to:
  /// **'جاهز ✓'**
  String get markReady;

  /// No description provided for @markPickedUp.
  ///
  /// In ar, this message translates to:
  /// **'الزبون استلم'**
  String get markPickedUp;

  /// No description provided for @noShow.
  ///
  /// In ar, this message translates to:
  /// **'الزبون ما إجا'**
  String get noShow;

  /// No description provided for @newOrderArrived.
  ///
  /// In ar, this message translates to:
  /// **'وصلك طلب جديد!'**
  String get newOrderArrived;

  /// No description provided for @orderStatusChanged.
  ///
  /// In ar, this message translates to:
  /// **'طلبك صار: {status}'**
  String orderStatusChanged(String status);

  /// No description provided for @declineConfirm.
  ///
  /// In ar, this message translates to:
  /// **'أكيد بدك تعتذري عن الطلب؟ الكمية بترجع للمنيو.'**
  String get declineConfirm;

  /// No description provided for @cancelAcceptedConfirm.
  ///
  /// In ar, this message translates to:
  /// **'أكيد بدك تلغي هالطلب؟ الزبون رح يشوف إنه انلغى، والكمية بترجع للمنيو.'**
  String get cancelAcceptedConfirm;

  /// No description provided for @noShowConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل إنه الزبون ما إجا؟ الطلب بينلغى.'**
  String get noShowConfirm;

  /// No description provided for @deliveryTo.
  ///
  /// In ar, this message translates to:
  /// **'توصيل لـ: {address}'**
  String deliveryTo(String address);

  /// No description provided for @pickupOrder.
  ///
  /// In ar, this message translates to:
  /// **'استلام من المطبخ'**
  String get pickupOrder;

  /// No description provided for @expectedIncome.
  ///
  /// In ar, this message translates to:
  /// **'دخل متوقّع'**
  String get expectedIncome;

  /// No description provided for @ordersToday.
  ///
  /// In ar, this message translates to:
  /// **'طلبات اليوم'**
  String get ordersToday;

  /// No description provided for @chat.
  ///
  /// In ar, this message translates to:
  /// **'محادثة'**
  String get chat;

  /// No description provided for @chatWithKitchen.
  ///
  /// In ar, this message translates to:
  /// **'احكي مع المطبخ'**
  String get chatWithKitchen;

  /// No description provided for @chatWithCustomer.
  ///
  /// In ar, this message translates to:
  /// **'احكي مع الزبون'**
  String get chatWithCustomer;

  /// No description provided for @chatPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'أرقام التلفون مخفية، والحكي بس من جوّا لُقمة'**
  String get chatPrivacy;

  /// No description provided for @typeMessage.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالة...'**
  String get typeMessage;

  /// No description provided for @noMessages.
  ///
  /// In ar, this message translates to:
  /// **'ما في رسائل لهلّق. ابدأ المحادثة'**
  String get noMessages;

  /// No description provided for @rateTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف كان الأكل؟'**
  String get rateTitle;

  /// No description provided for @rateCommentHint.
  ///
  /// In ar, this message translates to:
  /// **'احكي للناس عن تجربتك (اختياري)'**
  String get rateCommentHint;

  /// No description provided for @submitReview.
  ///
  /// In ar, this message translates to:
  /// **'ابعت التقييم'**
  String get submitReview;

  /// No description provided for @thanksForReview.
  ///
  /// In ar, this message translates to:
  /// **'شكراً على تقييمك!'**
  String get thanksForReview;

  /// No description provided for @yourReview.
  ///
  /// In ar, this message translates to:
  /// **'تقييمك'**
  String get yourReview;

  /// No description provided for @recentReviews.
  ///
  /// In ar, this message translates to:
  /// **'شو حكوا الزباين'**
  String get recentReviews;

  /// No description provided for @askLokma.
  ///
  /// In ar, this message translates to:
  /// **'اسأل لُقمة'**
  String get askLokma;

  /// No description provided for @searchHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: بدي إشي خفيف وصحي بأقل من 40 شيكل'**
  String get searchHint;

  /// No description provided for @searchThinking.
  ///
  /// In ar, this message translates to:
  /// **'لُقمة عم تدوّرلك بين المطابخ...'**
  String get searchThinking;

  /// No description provided for @understoodTitle.
  ///
  /// In ar, this message translates to:
  /// **'فهمت إنك بدك:'**
  String get understoodTitle;

  /// No description provided for @understoodNothing.
  ///
  /// In ar, this message translates to:
  /// **'ما لقطت تفاصيل محددة، فهاي الأطباق المتوفّرة.'**
  String get understoodNothing;

  /// No description provided for @foundN.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{لقيتلك طبق واحد} =2{لقيتلك طبقين} few{لقيتلك {n} أطباق} other{لقيتلك {n} طبق}}'**
  String foundN(int n);

  /// No description provided for @noResults.
  ///
  /// In ar, this message translates to:
  /// **'ما لقيت إشي بهالمواصفات. جرّب ترفع الميزانية أو تشيل شرط.'**
  String get noResults;

  /// No description provided for @basicSearch.
  ///
  /// In ar, this message translates to:
  /// **'بحث سريع'**
  String get basicSearch;

  /// No description provided for @searchExamples.
  ///
  /// In ar, this message translates to:
  /// **'اكتب زي ما بتحكي مع صاحبك'**
  String get searchExamples;

  /// No description provided for @exLight.
  ///
  /// In ar, this message translates to:
  /// **'خفيف وصحي بأقل من 40 شيكل'**
  String get exLight;

  /// No description provided for @exHearty.
  ///
  /// In ar, this message translates to:
  /// **'إشي بلدي مشبع'**
  String get exHearty;

  /// No description provided for @exSweet.
  ///
  /// In ar, this message translates to:
  /// **'حلو بدون مكسرات'**
  String get exSweet;

  /// No description provided for @exVeg.
  ///
  /// In ar, this message translates to:
  /// **'نباتي بدون غلوتين'**
  String get exVeg;

  /// No description provided for @rPrice.
  ///
  /// In ar, this message translates to:
  /// **'✓ {price} ضمن ميزانيتك'**
  String rPrice(String price);

  /// No description provided for @rWithout.
  ///
  /// In ar, this message translates to:
  /// **'بدون {what}'**
  String rWithout(String what);

  /// No description provided for @rTaste.
  ///
  /// In ar, this message translates to:
  /// **'لأنك بتحب: {what}'**
  String rTaste(String what);

  /// No description provided for @rKitchenAgain.
  ///
  /// In ar, this message translates to:
  /// **'من مطبخ طلبت منه قبل'**
  String get rKitchenAgain;

  /// No description provided for @rTopRated.
  ///
  /// In ar, this message translates to:
  /// **'تقييمه عالي'**
  String get rTopRated;

  /// No description provided for @maxPrice.
  ///
  /// In ar, this message translates to:
  /// **'لحد {price}'**
  String maxPrice(String price);

  /// No description provided for @forYou.
  ///
  /// In ar, this message translates to:
  /// **'مقترح إلك'**
  String get forYou;

  /// No description provided for @explainDish.
  ///
  /// In ar, this message translates to:
  /// **'اشرحلي هالطبق'**
  String get explainDish;

  /// No description provided for @explainTitle.
  ///
  /// In ar, this message translates to:
  /// **'شرح الطبق'**
  String get explainTitle;

  /// No description provided for @explainDisclaimer.
  ///
  /// In ar, this message translates to:
  /// **'الـAI بيساعد بالشرح، بس المعلومة المعتمدة عن الحساسية هي اللي أكّدها المطبخ.'**
  String get explainDisclaimer;

  /// No description provided for @explainFallback.
  ///
  /// In ar, this message translates to:
  /// **'{dish} من {kitchen}. {ingredients}'**
  String explainFallback(String dish, String kitchen, String ingredients);

  /// No description provided for @explainIngredients.
  ///
  /// In ar, this message translates to:
  /// **'المكوّنات: {list}.'**
  String explainIngredients(String list);

  /// No description provided for @aiDrafting.
  ///
  /// In ar, this message translates to:
  /// **'عم بكتب...'**
  String get aiDrafting;

  /// No description provided for @aiDraftDone.
  ///
  /// In ar, this message translates to:
  /// **'جهّزتلك وصف واقتراح. راجعيهم وعدّلي براحتك.'**
  String get aiDraftDone;

  /// No description provided for @aiDraftNeedName.
  ///
  /// In ar, this message translates to:
  /// **'اكتبي اسم الطبق أول'**
  String get aiDraftNeedName;

  /// No description provided for @suggestedPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر المقترح: {low}–{high}'**
  String suggestedPrice(String low, String high);

  /// No description provided for @marketPrice.
  ///
  /// In ar, this message translates to:
  /// **'أطباق مشابهة بالمنطقة بتنباع بحوالي {price}'**
  String marketPrice(String price);

  /// No description provided for @aiAllergenNote.
  ///
  /// In ar, this message translates to:
  /// **'الـAI اقترح مسببات حساسية. راجعيها وأكّديها بنفسك.'**
  String get aiAllergenNote;

  /// No description provided for @replaceDescription.
  ///
  /// In ar, this message translates to:
  /// **'بدك أستبدل الوصف الموجود؟'**
  String get replaceDescription;

  /// No description provided for @replace.
  ///
  /// In ar, this message translates to:
  /// **'استبدل'**
  String get replace;

  /// No description provided for @forecastTab.
  ///
  /// In ar, this message translates to:
  /// **'توقّعات'**
  String get forecastTab;

  /// No description provided for @forecastTitle.
  ///
  /// In ar, this message translates to:
  /// **'شو تحضّري ليوم {day}؟'**
  String forecastTitle(String day);

  /// No description provided for @forecastEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسا ما في مبيعات كفاية للتوقّع. بعد كم يوم بيع رح تبين هون اقتراحات.'**
  String get forecastEmpty;

  /// No description provided for @cookN.
  ///
  /// In ar, this message translates to:
  /// **'حضّري {n} صحون'**
  String cookN(int n);

  /// No description provided for @forecastBasisWeekday.
  ///
  /// In ar, this message translates to:
  /// **'بنفس اليوم بالأسابيع الماضية بعتي بالمعدّل {n}'**
  String forecastBasisWeekday(String n);

  /// No description provided for @forecastBasisOverall.
  ///
  /// In ar, this message translates to:
  /// **'بالمعدّل بتبيعي {n} باليوم'**
  String forecastBasisOverall(String n);

  /// No description provided for @leftoverAvg.
  ///
  /// In ar, this message translates to:
  /// **'بيضل بالمعدّل {n} صحن'**
  String leftoverAvg(String n);

  /// No description provided for @confidenceLow.
  ///
  /// In ar, this message translates to:
  /// **'تقدير أولي'**
  String get confidenceLow;

  /// No description provided for @applySuggestion.
  ///
  /// In ar, this message translates to:
  /// **'اعتمدي'**
  String get applySuggestion;

  /// No description provided for @applied.
  ///
  /// In ar, this message translates to:
  /// **'تم ✓'**
  String get applied;

  /// No description provided for @forecastHonest.
  ///
  /// In ar, this message translates to:
  /// **'التوقّعات بتصير أدق كل ما يزيد عدد الطلبات.'**
  String get forecastHonest;

  /// No description provided for @reportProblem.
  ///
  /// In ar, this message translates to:
  /// **'بلّغ عن مشكلة'**
  String get reportProblem;

  /// No description provided for @reportTitle.
  ///
  /// In ar, this message translates to:
  /// **'شو المشكلة؟'**
  String get reportTitle;

  /// No description provided for @reportDetails.
  ///
  /// In ar, this message translates to:
  /// **'احكيلنا أكتر (اختياري)'**
  String get reportDetails;

  /// No description provided for @reportSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت البلاغ'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In ar, this message translates to:
  /// **'وصلنا بلاغك، فريق لُقمة رح يتابعه'**
  String get reportSent;

  /// No description provided for @reason_food_quality.
  ///
  /// In ar, this message translates to:
  /// **'جودة الأكل'**
  String get reason_food_quality;

  /// No description provided for @reason_allergy.
  ///
  /// In ar, this message translates to:
  /// **'حساسية أو مكوّن مش مذكور'**
  String get reason_allergy;

  /// No description provided for @reason_no_show.
  ///
  /// In ar, this message translates to:
  /// **'حدا ما إجا'**
  String get reason_no_show;

  /// No description provided for @reason_late.
  ///
  /// In ar, this message translates to:
  /// **'تأخير'**
  String get reason_late;

  /// No description provided for @reason_behaviour.
  ///
  /// In ar, this message translates to:
  /// **'تصرّف مش لائق'**
  String get reason_behaviour;

  /// No description provided for @reason_hygiene.
  ///
  /// In ar, this message translates to:
  /// **'نظافة'**
  String get reason_hygiene;

  /// No description provided for @reason_other.
  ///
  /// In ar, this message translates to:
  /// **'إشي تاني'**
  String get reason_other;

  /// No description provided for @adminPanel.
  ///
  /// In ar, this message translates to:
  /// **'لوحة الإدارة'**
  String get adminPanel;

  /// No description provided for @adminOverview.
  ///
  /// In ar, this message translates to:
  /// **'نظرة عامة'**
  String get adminOverview;

  /// No description provided for @adminKitchens.
  ///
  /// In ar, this message translates to:
  /// **'المطابخ'**
  String get adminKitchens;

  /// No description provided for @adminReports.
  ///
  /// In ar, this message translates to:
  /// **'البلاغات'**
  String get adminReports;

  /// No description provided for @adminStatements.
  ///
  /// In ar, this message translates to:
  /// **'كشف شهري'**
  String get adminStatements;

  /// No description provided for @statPending.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الموافقة'**
  String get statPending;

  /// No description provided for @statApproved.
  ///
  /// In ar, this message translates to:
  /// **'مطابخ فعّالة'**
  String get statApproved;

  /// No description provided for @statOrdersToday.
  ///
  /// In ar, this message translates to:
  /// **'طلبات اليوم'**
  String get statOrdersToday;

  /// No description provided for @statOpenOrders.
  ///
  /// In ar, this message translates to:
  /// **'طلبات مفتوحة'**
  String get statOpenOrders;

  /// No description provided for @statOpenReports.
  ///
  /// In ar, this message translates to:
  /// **'بلاغات مفتوحة'**
  String get statOpenReports;

  /// No description provided for @statCustomers.
  ///
  /// In ar, this message translates to:
  /// **'زباين طلبوا'**
  String get statCustomers;

  /// No description provided for @approve.
  ///
  /// In ar, this message translates to:
  /// **'موافقة'**
  String get approve;

  /// No description provided for @suspend.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get suspend;

  /// No description provided for @reactivate.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تفعيل'**
  String get reactivate;

  /// No description provided for @kitchenStatusPending.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار'**
  String get kitchenStatusPending;

  /// No description provided for @kitchenStatusApproved.
  ///
  /// In ar, this message translates to:
  /// **'فعّال'**
  String get kitchenStatusApproved;

  /// No description provided for @kitchenStatusSuspended.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get kitchenStatusSuspended;

  /// No description provided for @suspendConfirm.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف هالمطبخ؟ أطباقه رح تختفي عن الزباين.'**
  String get suspendConfirm;

  /// No description provided for @privateAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان (خاص)'**
  String get privateAddress;

  /// No description provided for @noReports.
  ///
  /// In ar, this message translates to:
  /// **'ما في بلاغات مفتوحة'**
  String get noReports;

  /// No description provided for @resolve.
  ///
  /// In ar, this message translates to:
  /// **'تم الحل'**
  String get resolve;

  /// No description provided for @resolveNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة (اختياري)'**
  String get resolveNote;

  /// No description provided for @resolved.
  ///
  /// In ar, this message translates to:
  /// **'محلول'**
  String get resolved;

  /// No description provided for @showResolved.
  ///
  /// In ar, this message translates to:
  /// **'اعرض المحلولة كمان'**
  String get showResolved;

  /// No description provided for @orderRef.
  ///
  /// In ar, this message translates to:
  /// **'طلب #{n}'**
  String orderRef(int n);

  /// No description provided for @month.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get month;

  /// No description provided for @feeRate.
  ///
  /// In ar, this message translates to:
  /// **'نسبة الرسوم %'**
  String get feeRate;

  /// No description provided for @completedOrders.
  ///
  /// In ar, this message translates to:
  /// **'طلبات مكتملة'**
  String get completedOrders;

  /// No description provided for @gross.
  ///
  /// In ar, this message translates to:
  /// **'المبيعات'**
  String get gross;

  /// No description provided for @fee.
  ///
  /// In ar, this message translates to:
  /// **'الرسوم'**
  String get fee;

  /// No description provided for @declinedShort.
  ///
  /// In ar, this message translates to:
  /// **'اعتذارات'**
  String get declinedShort;

  /// No description provided for @noShowsShort.
  ///
  /// In ar, this message translates to:
  /// **'ما إجوا'**
  String get noShowsShort;

  /// No description provided for @totals.
  ///
  /// In ar, this message translates to:
  /// **'المجموع'**
  String get totals;

  /// No description provided for @noStatement.
  ///
  /// In ar, this message translates to:
  /// **'ما في طلبات بهالشهر'**
  String get noStatement;

  /// No description provided for @adminOnly.
  ///
  /// In ar, this message translates to:
  /// **'هاي الصفحة للإدارة بس'**
  String get adminOnly;

  /// No description provided for @deleteAccount.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف حسابك نهائياً؟'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In ar, this message translates to:
  /// **'رح ينحذف اسمك ورقمك ورسائلك ومطبخك (إذا عندك). الطلبات القديمة بتضل بالسجلات بدون أي معلومة عنك. ما في رجعة.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In ar, this message translates to:
  /// **'آه، احذف حسابي'**
  String get deleteAccountConfirm;

  /// No description provided for @accountDeleted.
  ///
  /// In ar, this message translates to:
  /// **'انحذف حسابك. منتمنالك كل خير'**
  String get accountDeleted;

  /// No description provided for @errOpenOrders.
  ///
  /// In ar, this message translates to:
  /// **'في طلبات لسا مفتوحة. خلّصها أو ألغيها قبل ما تحذف الحساب.'**
  String get errOpenOrders;

  /// No description provided for @tabAsk.
  ///
  /// In ar, this message translates to:
  /// **'اسأل AI'**
  String get tabAsk;

  /// No description provided for @homeAskTitle.
  ///
  /// In ar, this message translates to:
  /// **'اسأل الـAI شو تاكل'**
  String get homeAskTitle;

  /// No description provided for @avoidChip.
  ///
  /// In ar, this message translates to:
  /// **'الـAI بيتجنّب: {list}'**
  String avoidChip(String list);

  /// No description provided for @avoidChipNone.
  ///
  /// In ar, this message translates to:
  /// **'ما حدّدت شو بتتجنّب'**
  String get avoidChipNone;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @allFilter.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get allFilter;

  /// No description provided for @aiPicks.
  ///
  /// In ar, this message translates to:
  /// **'الـAI اختارلك هدول'**
  String get aiPicks;

  /// No description provided for @aiPicksSub.
  ///
  /// In ar, this message translates to:
  /// **'على ذوقك، وما في إشي فيه {list}.'**
  String aiPicksSub(String list);

  /// No description provided for @aiPicksSubNone.
  ///
  /// In ar, this message translates to:
  /// **'حسب طلباتك وذوقك'**
  String get aiPicksSubNone;

  /// No description provided for @flagSafe.
  ///
  /// In ar, this message translates to:
  /// **'AI: آمن إلك، بدون {list}'**
  String flagSafe(String list);

  /// No description provided for @flagHas.
  ///
  /// In ar, this message translates to:
  /// **'AI: فيه {list}، وإنت بتتجنّبه'**
  String flagHas(String list);

  /// No description provided for @avoidNuts.
  ///
  /// In ar, this message translates to:
  /// **'مكسرات وفول سوداني'**
  String get avoidNuts;

  /// No description provided for @avoidMore.
  ///
  /// In ar, this message translates to:
  /// **'حساسيات أقل شيوعاً'**
  String get avoidMore;

  /// No description provided for @avoidLess.
  ///
  /// In ar, this message translates to:
  /// **'خبّي الأقل شيوعاً'**
  String get avoidLess;

  /// No description provided for @avoidTitle.
  ///
  /// In ar, this message translates to:
  /// **'شو بيتجنّب الـAI عنك'**
  String get avoidTitle;

  /// No description provided for @avoidBody.
  ///
  /// In ar, this message translates to:
  /// **'الـAI بيفحص كل منيو وكل جواب وكل طلب على هالقائمة. ما حدا غيرك بيشوفها.'**
  String get avoidBody;

  /// No description provided for @avoidGuest.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخول منشان تحفظ شو بتتجنّب.'**
  String get avoidGuest;

  /// No description provided for @dishWarn.
  ///
  /// In ar, this message translates to:
  /// **'هالطبق فيه {list}، وإنت بتتجنّبه. اسأل الطبّاخة قبل ما تطلب.'**
  String dishWarn(String list);

  /// No description provided for @dishSafe.
  ///
  /// In ar, this message translates to:
  /// **'الـAI فحص الطبق: ما فيه {list}.'**
  String dishSafe(String list);

  /// No description provided for @listJoin.
  ///
  /// In ar, this message translates to:
  /// **' و'**
  String get listJoin;

  /// No description provided for @cooksMenuToday.
  ///
  /// In ar, this message translates to:
  /// **'منيو اليوم من حواليك'**
  String get cooksMenuToday;

  /// No description provided for @orderAiSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك للمطبخ'**
  String get orderAiSent;

  /// No description provided for @kitchenBadge.
  ///
  /// In ar, this message translates to:
  /// **'طبّاخ/ة'**
  String get kitchenBadge;

  /// No description provided for @aiHelper.
  ///
  /// In ar, this message translates to:
  /// **'مساعد الـAI'**
  String get aiHelper;

  /// No description provided for @askSub.
  ///
  /// In ar, this message translates to:
  /// **'كل جواب بينفحص على: {list}.'**
  String askSub(String list);

  /// No description provided for @askHidden.
  ///
  /// In ar, this message translates to:
  /// **'خبّيت {n} أطباق فيها {list}، لأنك بتتجنّبه.'**
  String askHidden(int n, String list);

  /// No description provided for @cartTitle.
  ///
  /// In ar, this message translates to:
  /// **'سلتك'**
  String get cartTitle;

  /// No description provided for @viewCart.
  ///
  /// In ar, this message translates to:
  /// **'شوف السلة'**
  String get viewCart;

  /// No description provided for @cartItems.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{طبق واحد} =2{طبقين} few{{n} أطباق} many{{n} طبق} other{{n} طبق}}'**
  String cartItems(int n);

  /// No description provided for @cartEmpty.
  ///
  /// In ar, this message translates to:
  /// **'سلتك فاضية.'**
  String get cartEmpty;

  /// No description provided for @addToCart.
  ///
  /// In ar, this message translates to:
  /// **'زيد للسلة · {total}'**
  String addToCart(String total);

  /// No description provided for @addedToCart.
  ///
  /// In ar, this message translates to:
  /// **'انضاف {name} للسلة'**
  String addedToCart(String name);

  /// No description provided for @newCartTitle.
  ///
  /// In ar, this message translates to:
  /// **'تبلّش سلة جديدة؟'**
  String get newCartTitle;

  /// No description provided for @newCartBody.
  ///
  /// In ar, this message translates to:
  /// **'سلتك فيها أكل من {kitchen} ليوم تاني أو من مطبخ تاني. كل طلب بيكون من مطبخ واحد وليوم واحد. بدك تفضّي السلة وتزيد هالطبق؟'**
  String newCartBody(String kitchen);

  /// No description provided for @newCartYes.
  ///
  /// In ar, this message translates to:
  /// **'آه، سلة جديدة'**
  String get newCartYes;

  /// No description provided for @cartFull.
  ///
  /// In ar, this message translates to:
  /// **'السلة فيها 20 صنف، هاد الحد للطلب الواحد.'**
  String get cartFull;

  /// No description provided for @cartWarn.
  ///
  /// In ar, this message translates to:
  /// **'{names}: فيه {list}، وإنت بتتجنّبه.'**
  String cartWarn(String names, String list);

  /// No description provided for @removeIt.
  ///
  /// In ar, this message translates to:
  /// **'شيله من السلة'**
  String get removeIt;

  /// No description provided for @cartSafe.
  ///
  /// In ar, this message translates to:
  /// **'الـAI فحص سلتك: ما في {list}.'**
  String cartSafe(String list);

  /// No description provided for @cartSafeNone.
  ///
  /// In ar, this message translates to:
  /// **'الـAI فحص سلتك. ما في إشي لازم تنتبه عليه.'**
  String get cartSafeNone;

  /// No description provided for @subtotalLine.
  ///
  /// In ar, this message translates to:
  /// **'الأكل'**
  String get subtotalLine;

  /// No description provided for @cartFrom.
  ///
  /// In ar, this message translates to:
  /// **'من {kitchen} · {day}'**
  String cartFrom(String kitchen, String day);

  /// No description provided for @oneLess.
  ///
  /// In ar, this message translates to:
  /// **'واحد أقل'**
  String get oneLess;

  /// No description provided for @oneMore.
  ///
  /// In ar, this message translates to:
  /// **'واحد كمان'**
  String get oneMore;

  /// No description provided for @photoTip.
  ///
  /// In ar, this message translates to:
  /// **'الأطباق اللي إلها صورة حقيقية بتنطلب أكتر. صوّري الطبق بضو النهار ومن فوق.'**
  String get photoTip;

  /// No description provided for @noPhotoYet.
  ///
  /// In ar, this message translates to:
  /// **'بدون صورة: زيدي صورة'**
  String get noPhotoYet;

  /// No description provided for @nearbyKitchens.
  ///
  /// In ar, this message translates to:
  /// **'مطابخ قريبة منك'**
  String get nearbyKitchens;

  /// No description provided for @kmAway.
  ///
  /// In ar, this message translates to:
  /// **'{km} كم'**
  String kmAway(String km);

  /// No description provided for @noKitchensInRadius.
  ///
  /// In ar, this message translates to:
  /// **'ما في مطابخ فاتحة هلأ ضمن {km} كم.'**
  String noKitchensInRadius(String km);

  /// No description provided for @widenRadius.
  ///
  /// In ar, this message translates to:
  /// **'وسّع البحث لـ{km} كم'**
  String widenRadius(String km);

  /// No description provided for @chooseTown.
  ///
  /// In ar, this message translates to:
  /// **'اختار بلدك'**
  String get chooseTown;

  /// No description provided for @townUnknownHint.
  ///
  /// In ar, this message translates to:
  /// **'اختار بلدك لنرتّب المطابخ حسب المسافة.'**
  String get townUnknownHint;

  /// No description provided for @dishesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{طبق واحد} =2{طبقين} other{{count} أطباق}}'**
  String dishesCount(int count);

  /// No description provided for @upToPrice.
  ///
  /// In ar, this message translates to:
  /// **'لحد {price}'**
  String upToPrice(String price);

  /// No description provided for @kitchenNotTakingOrders.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ مش مستقبل طلبات هلأ.'**
  String get kitchenNotTakingOrders;

  /// No description provided for @kitchenUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ مش موجود أو مش متاح.'**
  String get kitchenUnavailable;

  /// No description provided for @menuTitle.
  ///
  /// In ar, this message translates to:
  /// **'المنيو'**
  String get menuTitle;

  /// No description provided for @noDishesThisDay.
  ///
  /// In ar, this message translates to:
  /// **'ما في أطباق بهاليوم.'**
  String get noDishesThisDay;

  /// No description provided for @reviewsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التقييمات'**
  String get reviewsTitle;

  /// No description provided for @noReviewsYet.
  ///
  /// In ar, this message translates to:
  /// **'لسا ما في تقييمات.'**
  String get noReviewsYet;

  /// No description provided for @orderAgain.
  ///
  /// In ar, this message translates to:
  /// **'اطلب مرة ثانية'**
  String get orderAgain;

  /// No description provided for @reorderUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'مش متوفر اليوم: {names}'**
  String reorderUnavailable(String names);

  /// No description provided for @reorderNothing.
  ///
  /// In ar, this message translates to:
  /// **'ولا طبق من هالطلب متوفر اليوم.'**
  String get reorderNothing;

  /// No description provided for @smartSearchFallback.
  ///
  /// In ar, this message translates to:
  /// **'البحث الذكي مش متاح هلأ، هاي نتايج بحث عادي.'**
  String get smartSearchFallback;

  /// No description provided for @continueAsGuest.
  ///
  /// In ar, this message translates to:
  /// **'كمّل كضيف'**
  String get continueAsGuest;

  /// No description provided for @otpWrongLeft.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{الكود غلط، ضلّت محاولة وحدة} other{الكود غلط، ضلّ {count} محاولات}}'**
  String otpWrongLeft(int count);

  /// No description provided for @otpLocked.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كتير. اطلب رمز جديد بعد شوي.'**
  String get otpLocked;

  /// No description provided for @otpTooSoon.
  ///
  /// In ar, this message translates to:
  /// **'استنّى شوي قبل ما تطلب رمز جديد'**
  String get otpTooSoon;

  /// No description provided for @resendIn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الإرسال بعد {seconds} ث'**
  String resendIn(int seconds);

  /// No description provided for @devAccountsTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابات للتجربة (بس على الجهاز المحلي)'**
  String get devAccountsTitle;

  /// No description provided for @loginAsSeller.
  ///
  /// In ar, this message translates to:
  /// **'دخول كبائع'**
  String get loginAsSeller;

  /// No description provided for @loginAsShopper.
  ///
  /// In ar, this message translates to:
  /// **'دخول كمتسوق'**
  String get loginAsShopper;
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
