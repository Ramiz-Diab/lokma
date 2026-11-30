// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Lokma';

  @override
  String get tagline => 'Fresh home cooking from kitchens near you';

  @override
  String get aiBadge => 'AI';

  @override
  String get continueLabel => 'Continue';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Try again';

  @override
  String get loading => 'One moment...';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'We\'ll text you a code';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get phoneHint => '050-1234567';

  @override
  String get phoneInvalid =>
      'That number doesn\'t look right. Use an Israeli number like 050-1234567';

  @override
  String get sendCode => 'Send me the code';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSubtitle(String phone) {
    return 'We sent a 6-digit code to $phone';
  }

  @override
  String get otpLabel => 'Code';

  @override
  String get verify => 'Verify';

  @override
  String get otpInvalid => 'The code is wrong or has expired';

  @override
  String get resendCode => 'Resend code';

  @override
  String get changeNumber => 'Change number';

  @override
  String get onboardingTitle => 'Welcome to Lokma 👋';

  @override
  String get nameLabel => 'Your name';

  @override
  String get nameHint => 'The name the kitchen sees with your order';

  @override
  String get townLabel => 'Town';

  @override
  String get nameRequired => 'Please enter your name';

  @override
  String get tabHome => 'Home';

  @override
  String get tabOrders => 'My orders';

  @override
  String get tabKitchen => 'My kitchen';

  @override
  String get tabAccount => 'Account';

  @override
  String get browseAsGuest => 'Browse without signing in';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get language => 'Language';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get homeSearchHint =>
      'What are you hungry for? Say it in your own words...';

  @override
  String get todayMenu => 'Today\'s menu near you';

  @override
  String get noDishesYet => 'No dishes published in your area yet';

  @override
  String get startKitchenTitle => 'Do you cook and want to sell?';

  @override
  String get startKitchenBody =>
      'Open your kitchen on Lokma. AI helps with descriptions, prices and quantities.';

  @override
  String get startKitchenCta => 'Open your kitchen';

  @override
  String get loginRequired => 'Please sign in first';

  @override
  String get errGeneric => 'Something went wrong. Try again shortly';

  @override
  String get errNetwork => 'Connection problem';

  @override
  String get errSoldOut => 'This dish is sold out';

  @override
  String get errKitchenUnavailable => 'This kitchen isn\'t available right now';

  @override
  String get errDishUnavailable => 'This dish isn\'t available right now';

  @override
  String get errBadDay => 'You can\'t order for that day';

  @override
  String get errNoDelivery => 'This kitchen doesn\'t deliver';

  @override
  String get errAddressRequired => 'Please enter a delivery address';

  @override
  String get errOwnKitchen => 'You can\'t order from your own kitchen';

  @override
  String get errForbidden => 'You don\'t have permission to do that';

  @override
  String get errBadTransition => 'The order status can\'t change that way';

  @override
  String errBelowSold(String sold) {
    return 'You can\'t go below what\'s already sold ($sold)';
  }

  @override
  String get errConfig =>
      'The app isn\'t connected to a server. Run it with SUPABASE_URL and SUPABASE_ANON_KEY';
}
