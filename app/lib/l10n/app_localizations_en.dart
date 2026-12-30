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
  String get loginSubtitle => 'We\'ll email you a code';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailHint => 'name@gmail.com';

  @override
  String get emailInvalid =>
      'That email doesn\'t look right. Use one like name@gmail.com';

  @override
  String get orWord => 'or';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get changeEmail => 'Change email';

  @override
  String get sendCode => 'Send me the code';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSubtitle(String email) {
    return 'We sent a 6-digit code to $email. Can\'t find it? Check spam.';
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
  String get onboardingTitle => 'Welcome to Lokma';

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
      'The app isn\'t connected to Firebase. Run it with env.json (see README)';

  @override
  String get kitchenSetupTitle => 'Open your kitchen';

  @override
  String get kitchenEditTitle => 'Kitchen details';

  @override
  String get kitchenName => 'Kitchen name';

  @override
  String get kitchenNameHint => 'e.g. Umm Salim\'s Kitchen';

  @override
  String get kitchenBio => 'A few words about you and your food';

  @override
  String get kitchenAddress => 'Exact pickup address';

  @override
  String get kitchenAddressNote =>
      'Only shown to a customer after you accept their order';

  @override
  String get pickupNotes => 'Pickup notes (optional)';

  @override
  String get pickupNotesHint => 'e.g. 2nd floor, ring the bell';

  @override
  String get delivers => 'I deliver to customers';

  @override
  String get deliveryFee => 'Delivery fee';

  @override
  String get kitchenPending =>
      'Your kitchen is waiting for approval by the Lokma team. You can prepare your menu now.';

  @override
  String get kitchenSuspended =>
      'Your kitchen is temporarily suspended. Contact us.';

  @override
  String get kitchenApproved => 'Your kitchen is open to customers ✓';

  @override
  String get fieldRequired => 'Required';

  @override
  String get myDishes => 'My dishes';

  @override
  String get addDish => 'New dish';

  @override
  String get editDish => 'Edit dish';

  @override
  String get noDishes => 'No dishes yet. Add your first one!';

  @override
  String get dishName => 'Dish name';

  @override
  String get dishNameHint => 'e.g. Maqluba with chicken';

  @override
  String get dishIngredients => 'Ingredients';

  @override
  String get dishIngredientsHint => 'rice, chicken, eggplant, almonds...';

  @override
  String get dishDescription => 'Description';

  @override
  String get price => 'Price';

  @override
  String get priceInvalid => 'Enter a price between 1 and 1000 ₪';

  @override
  String get tags => 'What describes it?';

  @override
  String get allergensTitle => 'Allergens';

  @override
  String get allergensHelp =>
      'Select everything in the dish. People with allergies rely on this.';

  @override
  String get allergensConfirm =>
      'I confirm the allergen list is correct and complete';

  @override
  String get allergensMustConfirm =>
      'You must confirm allergens before the dish is shown';

  @override
  String get allergensNotConfirmed => 'Allergens not confirmed · dish hidden';

  @override
  String get dishHidden => 'Hidden';

  @override
  String get dishActive => 'Shown on menu';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get deleteDish => 'Delete dish';

  @override
  String get deleteDishConfirm => 'Delete this dish?';

  @override
  String get dishHiddenInstead =>
      'This dish was already ordered, so it was hidden instead of deleted.';

  @override
  String get delete => 'Delete';

  @override
  String get aiWriteForMe => 'Write a description & suggest a price';

  @override
  String get portionsFor => 'Portions for';

  @override
  String portionsLeft(int left, int total) {
    return '$left of $total left';
  }

  @override
  String get notCooking => 'Not cooking';

  @override
  String get setPortions => 'How many portions?';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get saved => 'Saved ✓';

  @override
  String get allergen_gluten => 'Gluten (wheat)';

  @override
  String get allergen_dairy => 'Dairy';

  @override
  String get allergen_eggs => 'Eggs';

  @override
  String get allergen_fish => 'Fish';

  @override
  String get allergen_shellfish => 'Shellfish';

  @override
  String get allergen_peanuts => 'Peanuts';

  @override
  String get allergen_treeNuts => 'Tree nuts';

  @override
  String get allergen_soy => 'Soy';

  @override
  String get allergen_sesame => 'Sesame/tahini';

  @override
  String get allergen_celery => 'Celery';

  @override
  String get allergen_mustard => 'Mustard';

  @override
  String get allergen_sulphites => 'Sulphites';

  @override
  String get tag_light => 'Light';

  @override
  String get tag_healthy => 'Healthy';

  @override
  String get tag_vegetarian => 'Vegetarian';

  @override
  String get tag_vegan => 'Vegan';

  @override
  String get tag_sweet => 'Sweet';

  @override
  String get tag_hearty => 'Hearty';

  @override
  String get tag_meat => 'Meat';

  @override
  String get tag_chicken => 'Chicken';

  @override
  String get tag_fish => 'Fish';

  @override
  String get tag_traditional => 'Traditional';

  @override
  String get tag_spicy => 'Spicy';

  @override
  String get soldOut => 'Sold out';

  @override
  String onlyLeft(int n) {
    return 'Only $n left!';
  }

  @override
  String available(int n) {
    return '$n available';
  }

  @override
  String km(String n) {
    return '$n km';
  }

  @override
  String reviewsCount(int n) {
    return '$n reviews';
  }

  @override
  String get pickFromKitchen => 'Pick up from kitchen';

  @override
  String kitchenDelivers(String fee) {
    return 'Kitchen delivers (+$fee)';
  }

  @override
  String get noDeliveryPickupOnly => 'Pickup only (no delivery)';

  @override
  String get whenLabel => 'When?';

  @override
  String get howLabel => 'How?';

  @override
  String get quantity => 'Quantity';

  @override
  String get noteLabel => 'Note for the kitchen (optional)';

  @override
  String get noteHint => 'e.g. no onions';

  @override
  String get deliveryAddressLabel => 'Delivery address';

  @override
  String get payOnPickup => 'Pay cash or Bit on pickup';

  @override
  String orderCta(String total) {
    return 'Order · $total';
  }

  @override
  String get addressPrivacyNote =>
      'The exact address is shown only after the kitchen accepts your order';

  @override
  String get ingredientsLabel => 'Ingredients';

  @override
  String allergensConfirmedBy(String cook) {
    return 'Confirmed by $cook';
  }

  @override
  String get noKnownAllergens => 'No known allergens according to the kitchen';

  @override
  String get allergyAdvice =>
      'If you have a severe allergy, message the kitchen before ordering.';

  @override
  String get orderPlaced => 'Order sent ✓';

  @override
  String orderTitle(int n) {
    return 'Order #$n';
  }

  @override
  String get status_sent => 'Sent, waiting for the kitchen';

  @override
  String get status_accepted => 'Accepted by the kitchen';

  @override
  String get status_rejected => 'Declined by the kitchen';

  @override
  String get status_ready => 'Ready for pickup';

  @override
  String get status_picked_up => 'Picked up';

  @override
  String get status_cancelled => 'Cancelled';

  @override
  String get pickupAddress => 'Pickup address';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String get cancelOrderConfirm => 'Cancel this order?';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get noOrdersYet => 'No orders yet';

  @override
  String get orderRejectedInfo =>
      'The kitchen declined this order. You were not charged.';

  @override
  String forDay(String day) {
    return 'For $day';
  }

  @override
  String get deliveryFeeLine => 'Delivery';

  @override
  String get totalLine => 'Total';

  @override
  String get kitchenMenu => 'Kitchen menu';

  @override
  String get kitchenOrdersTab => 'Orders';

  @override
  String get kitchenMenuTab => 'Menu';

  @override
  String get newOrders => 'New orders';

  @override
  String get inProgress => 'In progress';

  @override
  String get doneOrders => 'Done';

  @override
  String get noKitchenOrders =>
      'No orders yet. New orders appear here instantly.';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get markReady => 'Ready ✓';

  @override
  String get markPickedUp => 'Picked up';

  @override
  String get noShow => 'Customer didn\'t come';

  @override
  String get newOrderArrived => 'New order!';

  @override
  String orderStatusChanged(String status) {
    return 'Your order is now: $status';
  }

  @override
  String get declineConfirm =>
      'Decline this order? Portions go back to the menu.';

  @override
  String get cancelAcceptedConfirm =>
      'Cancel this order? The customer will see it, and the portions go back to the menu.';

  @override
  String get noShowConfirm => 'Mark as no-show? The order will be cancelled.';

  @override
  String deliveryTo(String address) {
    return 'Deliver to: $address';
  }

  @override
  String get pickupOrder => 'Pickup';

  @override
  String get expectedIncome => 'Expected income';

  @override
  String get ordersToday => 'Today\'s orders';

  @override
  String get chat => 'Chat';

  @override
  String get chatWithKitchen => 'Message the kitchen';

  @override
  String get chatWithCustomer => 'Message the customer';

  @override
  String get chatPrivacy =>
      'Phone numbers stay hidden; chat stays inside Lokma';

  @override
  String get typeMessage => 'Type a message...';

  @override
  String get noMessages => 'No messages yet. Say hello';

  @override
  String get rateTitle => 'How was the food?';

  @override
  String get rateCommentHint => 'Tell others about it (optional)';

  @override
  String get submitReview => 'Send rating';

  @override
  String get thanksForReview => 'Thanks for your rating!';

  @override
  String get yourReview => 'Your rating';

  @override
  String get recentReviews => 'What customers say';

  @override
  String get askLokma => 'Ask Lokma';

  @override
  String get searchHint => 'e.g. something light and healthy under 40 shekels';

  @override
  String get searchThinking => 'Lokma is searching the kitchens...';

  @override
  String get understoodTitle => 'I understood you want:';

  @override
  String get understoodNothing =>
      'No specific details found, so here\'s what\'s available.';

  @override
  String foundN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Found $n dishes',
      one: 'Found 1 dish',
    );
    return '$_temp0';
  }

  @override
  String get noResults =>
      'Nothing matches. Try a bigger budget or one condition less.';

  @override
  String get basicSearch => 'Quick search';

  @override
  String get searchExamples => 'Write it like you\'d tell a friend';

  @override
  String get exLight => 'light and healthy under 40 shekels';

  @override
  String get exHearty => 'something hearty and traditional';

  @override
  String get exSweet => 'sweet without nuts';

  @override
  String get exVeg => 'vegetarian, no gluten';

  @override
  String rPrice(String price) {
    return '✓ $price within budget';
  }

  @override
  String rWithout(String what) {
    return 'no $what';
  }

  @override
  String rTaste(String what) {
    return 'Because you like: $what';
  }

  @override
  String get rKitchenAgain => 'From a kitchen you ordered from';

  @override
  String get rTopRated => 'Top rated';

  @override
  String maxPrice(String price) {
    return 'up to $price';
  }

  @override
  String get forYou => 'For you';

  @override
  String get explainDish => 'Explain this dish';

  @override
  String get explainTitle => 'About this dish';

  @override
  String get explainDisclaimer =>
      'AI helps explain, but the allergen info that counts is what the kitchen confirmed.';

  @override
  String explainFallback(String dish, String kitchen, String ingredients) {
    return '$dish from $kitchen. $ingredients';
  }

  @override
  String explainIngredients(String list) {
    return 'Ingredients: $list.';
  }

  @override
  String get aiDrafting => 'Writing...';

  @override
  String get aiDraftDone =>
      'Here\'s a description and suggestions. Review and edit freely.';

  @override
  String get aiDraftNeedName => 'Write the dish name first';

  @override
  String suggestedPrice(String low, String high) {
    return 'Suggested price: $low–$high';
  }

  @override
  String marketPrice(String price) {
    return 'Similar dishes nearby sell for about $price';
  }

  @override
  String get aiAllergenNote =>
      'AI suggested allergens. Review and confirm them yourself.';

  @override
  String get replaceDescription => 'Replace the current description?';

  @override
  String get replace => 'Replace';

  @override
  String get forecastTab => 'Forecast';

  @override
  String forecastTitle(String day) {
    return 'What to cook for $day?';
  }

  @override
  String get forecastEmpty =>
      'Not enough sales yet. After a few days of selling, suggestions appear here.';

  @override
  String cookN(int n) {
    return 'Cook $n portions';
  }

  @override
  String forecastBasisWeekday(String n) {
    return 'On this weekday you sold $n on average';
  }

  @override
  String forecastBasisOverall(String n) {
    return 'You sell $n a day on average';
  }

  @override
  String leftoverAvg(String n) {
    return '$n portions left over on average';
  }

  @override
  String get confidenceLow => 'Early estimate';

  @override
  String get applySuggestion => 'Apply';

  @override
  String get applied => 'Done ✓';

  @override
  String get forecastHonest => 'Forecasts get better as more orders come in.';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get reportTitle => 'What went wrong?';

  @override
  String get reportDetails => 'Tell us more (optional)';

  @override
  String get reportSend => 'Send report';

  @override
  String get reportSent => 'Report received. The Lokma team will follow up';

  @override
  String get reason_food_quality => 'Food quality';

  @override
  String get reason_allergy => 'Allergy or undeclared ingredient';

  @override
  String get reason_no_show => 'Someone didn\'t show up';

  @override
  String get reason_late => 'Late';

  @override
  String get reason_behaviour => 'Inappropriate behaviour';

  @override
  String get reason_hygiene => 'Hygiene';

  @override
  String get reason_other => 'Something else';

  @override
  String get adminPanel => 'Admin';

  @override
  String get adminOverview => 'Overview';

  @override
  String get adminKitchens => 'Kitchens';

  @override
  String get adminReports => 'Reports';

  @override
  String get adminStatements => 'Monthly statement';

  @override
  String get statPending => 'Awaiting approval';

  @override
  String get statApproved => 'Active kitchens';

  @override
  String get statOrdersToday => 'Orders today';

  @override
  String get statOpenOrders => 'Open orders';

  @override
  String get statOpenReports => 'Open reports';

  @override
  String get statCustomers => 'Customers who ordered';

  @override
  String get approve => 'Approve';

  @override
  String get suspend => 'Suspend';

  @override
  String get reactivate => 'Reactivate';

  @override
  String get kitchenStatusPending => 'Pending';

  @override
  String get kitchenStatusApproved => 'Active';

  @override
  String get kitchenStatusSuspended => 'Suspended';

  @override
  String get suspendConfirm =>
      'Suspend this kitchen? Its dishes will disappear for customers.';

  @override
  String get privateAddress => 'Address (private)';

  @override
  String get noReports => 'No open reports';

  @override
  String get resolve => 'Resolved';

  @override
  String get resolveNote => 'Note (optional)';

  @override
  String get resolved => 'Resolved';

  @override
  String get showResolved => 'Show resolved too';

  @override
  String orderRef(int n) {
    return 'Order #$n';
  }

  @override
  String get month => 'Month';

  @override
  String get feeRate => 'Fee rate %';

  @override
  String get completedOrders => 'Completed orders';

  @override
  String get gross => 'Sales';

  @override
  String get fee => 'Fee';

  @override
  String get declinedShort => 'Declined';

  @override
  String get noShowsShort => 'No-shows';

  @override
  String get totals => 'Total';

  @override
  String get noStatement => 'No orders this month';

  @override
  String get adminOnly => 'This page is for admins only';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account permanently?';

  @override
  String get deleteAccountBody =>
      'Your name, number, messages and kitchen (if any) will be deleted. Past orders stay in the records without anything identifying you. This can\'t be undone.';

  @override
  String get deleteAccountConfirm => 'Yes, delete it';

  @override
  String get accountDeleted => 'Your account was deleted. All the best';

  @override
  String get errOpenOrders =>
      'You have orders in progress. Finish or cancel them before deleting your account.';

  @override
  String get tabAsk => 'Ask AI';

  @override
  String get homeAskTitle => 'Ask AI what to eat';

  @override
  String avoidChip(String list) {
    return 'AI avoids: $list';
  }

  @override
  String get avoidChipNone => 'No food rules set';

  @override
  String get edit => 'Edit';

  @override
  String get allFilter => 'All';

  @override
  String get aiPicks => 'AI picked these for you';

  @override
  String aiPicksSub(String list) {
    return 'Matched to your taste. Nothing with $list.';
  }

  @override
  String get aiPicksSubNone => 'Based on your past orders and your taste';

  @override
  String flagSafe(String list) {
    return 'AI: safe for you, no $list';
  }

  @override
  String flagHas(String list) {
    return 'AI: has $list, which you avoid';
  }

  @override
  String get avoidNuts => 'Nuts and peanuts';

  @override
  String get avoidMore => 'Less common allergies';

  @override
  String get avoidLess => 'Hide less common';

  @override
  String get avoidTitle => 'What AI avoids for you';

  @override
  String get avoidBody =>
      'AI checks every menu, answer and order against this list. Only you can see it.';

  @override
  String get avoidGuest => 'Sign in to save what you avoid.';

  @override
  String dishWarn(String list) {
    return 'This dish has $list, which you avoid. Ask the cook before you order.';
  }

  @override
  String dishSafe(String list) {
    return 'AI checked this dish: no $list.';
  }

  @override
  String get listJoin => ', ';

  @override
  String get cooksMenuToday => 'Today\'s menu near you';

  @override
  String get orderAiSent => 'The kitchen got your order';

  @override
  String get kitchenBadge => 'Cook';

  @override
  String get aiHelper => 'AI helper';

  @override
  String askSub(String list) {
    return 'Every answer is checked for $list.';
  }

  @override
  String askHidden(int n, String list) {
    return 'I hid $n dishes with $list, because you avoid it.';
  }

  @override
  String get cartTitle => 'Your cart';

  @override
  String get viewCart => 'View cart';

  @override
  String cartItems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get cartEmpty => 'Your cart is empty.';

  @override
  String addToCart(String total) {
    return 'Add to cart · $total';
  }

  @override
  String addedToCart(String name) {
    return 'Added $name';
  }

  @override
  String get newCartTitle => 'Start a new cart?';

  @override
  String newCartBody(String kitchen) {
    return 'Your cart has food from $kitchen for another day or kitchen. Each order is from one kitchen for one day. Empty the cart and add this dish?';
  }

  @override
  String get newCartYes => 'Yes, new cart';

  @override
  String get cartFull => 'The cart has 20 dishes, the most one order can take.';

  @override
  String cartWarn(String names, String list) {
    return '$names has $list, which you avoid.';
  }

  @override
  String get removeIt => 'Remove it';

  @override
  String cartSafe(String list) {
    return 'AI checked your cart: no $list.';
  }

  @override
  String get cartSafeNone => 'AI checked your cart. Nothing to flag.';

  @override
  String get subtotalLine => 'Food';

  @override
  String cartFrom(String kitchen, String day) {
    return 'From $kitchen · $day';
  }

  @override
  String get oneLess => 'One less';

  @override
  String get oneMore => 'One more';

  @override
  String get photoTip =>
      'Dishes with a real photo get ordered more. Shoot in daylight, from above.';

  @override
  String get noPhotoYet => 'No photo yet: add one';

  @override
  String get nearbyKitchens => 'Kitchens near you';

  @override
  String kmAway(String km) {
    return '$km km';
  }

  @override
  String noKitchensInRadius(String km) {
    return 'No open kitchens within $km km right now.';
  }

  @override
  String widenRadius(String km) {
    return 'Widen to $km km';
  }

  @override
  String get chooseTown => 'Choose your town';

  @override
  String get townUnknownHint =>
      'Choose your town to sort kitchens by distance.';

  @override
  String dishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes',
      one: '1 dish',
    );
    return '$_temp0';
  }

  @override
  String upToPrice(String price) {
    return 'Up to $price';
  }

  @override
  String get kitchenNotTakingOrders =>
      'This kitchen isn\'t taking orders right now.';

  @override
  String get kitchenUnavailable => 'This kitchen isn\'t available.';

  @override
  String get menuTitle => 'Menu';

  @override
  String get noDishesThisDay => 'No dishes on this day.';

  @override
  String get reviewsTitle => 'Reviews';

  @override
  String get noReviewsYet => 'No reviews yet.';

  @override
  String get orderAgain => 'Order again';

  @override
  String reorderUnavailable(String names) {
    return 'Not available today: $names';
  }

  @override
  String get reorderNothing => 'None of these dishes are available today.';

  @override
  String get smartSearchFallback =>
      'Smart search isn\'t available right now, showing regular results.';

  @override
  String get continueAsGuest => 'Continue as guest';

  @override
  String otpWrongLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wrong code, $count tries left',
      one: 'Wrong code, 1 try left',
    );
    return '$_temp0';
  }

  @override
  String get otpLocked =>
      'Too many tries. Ask for a new code in a few minutes.';

  @override
  String get otpTooSoon => 'Wait a moment before asking for a new code';

  @override
  String resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get devAccountsTitle => 'Test accounts (local only)';

  @override
  String get loginAsSeller => 'Log in as seller';

  @override
  String get loginAsShopper => 'Log in as shopper';
}
