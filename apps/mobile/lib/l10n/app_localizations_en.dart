// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Nutri AI';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get add => 'Add';

  @override
  String get done => 'Done';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get undo => 'Undo';

  @override
  String get close => 'Close';

  @override
  String get loading => 'Loading…';

  @override
  String get errorNetwork =>
      'We couldn\'t connect. Check your connection and try again.';

  @override
  String get errorSessionExpired =>
      'Your session expired. Please sign in again.';

  @override
  String get errorValidation => 'Please review the information you entered.';

  @override
  String get errorNotFound => 'We couldn\'t find what you were looking for.';

  @override
  String get errorServer =>
      'Something went wrong on our side. Please try again in a few minutes.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get errorInvalidCredentials => 'Incorrect email or password.';

  @override
  String get errorEmailTaken => 'An account with that email already exists.';

  @override
  String get errorUnderage =>
      'Nutri AI is only available to people aged 18 or older.';

  @override
  String get welcomeTitle => 'Eat calmly,\ntrack clearly';

  @override
  String get welcomeSubtitle =>
      'Your food and wellness journal, free of guilt and judgment.';

  @override
  String get welcomeCreateAccount => 'Create account';

  @override
  String get welcomeLogin => 'I already have an account';

  @override
  String get wellnessDisclaimer =>
      'Nutri AI is a general wellness tool. It does not provide diagnosis or treatment and does not replace advice from health professionals.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get displayNameLabel => 'Name (optional)';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginButton => 'Sign in';

  @override
  String get registerTitle => 'Create account';

  @override
  String get registerButton => 'Create account';

  @override
  String get emailRequired => 'Enter your email';

  @override
  String get emailInvalid => 'Enter a valid email';

  @override
  String get passwordRequired => 'Enter your password';

  @override
  String get passwordTooShort => 'Password must be at least 10 characters';

  @override
  String get confirmAdultLabel => 'I confirm I am 18 years or older';

  @override
  String get confirmAdultRequired => 'You need to confirm you are 18 or older';

  @override
  String get acceptTermsLabel => 'I accept the terms and the privacy policy';

  @override
  String get acceptTermsRequired => 'You need to accept the terms to continue';

  @override
  String get noAccountCta => 'No account? Create one';

  @override
  String get haveAccountCta => 'Already have an account? Sign in';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get onboardingTitle => 'Tell us about you';

  @override
  String onboardingStepOf(String current, String total) {
    return 'Step $current of $total';
  }

  @override
  String get birthDateTitle => 'When were you born?';

  @override
  String get birthDateSelect => 'Choose date';

  @override
  String get birthDateRequired => 'Choose your date of birth';

  @override
  String get sexTitle => 'Biological sex';

  @override
  String get sexHelp => 'We only use it to estimate your energy expenditure.';

  @override
  String get sexFemale => 'Female';

  @override
  String get sexMale => 'Male';

  @override
  String get bodyTitle => 'Height and weight';

  @override
  String get heightLabel => 'Height (cm)';

  @override
  String get weightLabel => 'Weight (kg)';

  @override
  String get heightRange => 'Enter a height between 120 and 230 cm';

  @override
  String get weightRange => 'Enter a weight between 35 and 300 kg';

  @override
  String get activityTitle => 'How active is your day-to-day?';

  @override
  String get activitySedentary => 'Sedentary';

  @override
  String get activitySedentaryHelp => 'Little movement, mostly sitting';

  @override
  String get activityLight => 'Light';

  @override
  String get activityLightHelp => 'Walks or light exercise 1–3 days';

  @override
  String get activityModerate => 'Moderate';

  @override
  String get activityModerateHelp => 'Moderate exercise 3–5 days';

  @override
  String get activityActive => 'Active';

  @override
  String get activityActiveHelp => 'Intense exercise 6–7 days';

  @override
  String get activityVeryActive => 'Very active';

  @override
  String get activityVeryActiveHelp =>
      'Physical job or demanding daily training';

  @override
  String get goalTitle => 'What is your goal?';

  @override
  String get goalLose => 'Lose weight';

  @override
  String get goalMaintain => 'Maintain my weight';

  @override
  String get goalGain => 'Gain weight';

  @override
  String get rateTitle => 'Weekly pace';

  @override
  String get rateNone => 'No weight change (0 kg)';

  @override
  String rateKg(String rate) {
    return '$rate kg per week';
  }

  @override
  String get rateHelp => 'A gradual pace is usually easier to sustain.';

  @override
  String get reviewTitle => 'Review your details';

  @override
  String get timezoneLabel => 'Time zone';

  @override
  String get calculateTargets => 'Calculate my targets';

  @override
  String get resultTitle => 'Your daily targets';

  @override
  String get resultSubtitle =>
      'They are an approximate reference calculated from your details.';

  @override
  String get minimumAppliedNote =>
      'We applied an energy minimum to look after you.';

  @override
  String get start => 'Get started';

  @override
  String get warningLowBmi =>
      'Based on your current weight, we set the goal to maintain. Taking care of yourself counts too.';

  @override
  String get warningRateClamped =>
      'We adjusted the weekly pace to a more gradual, sustainable one.';

  @override
  String get warningEnergyFloor =>
      'Your energy target was adjusted to a recommended minimum.';

  @override
  String get warningConsultProfessional =>
      'We suggest talking with a health professional who can support you with your goal.';

  @override
  String get warningGeneric =>
      'We reviewed your details and adjusted some values.';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get previousDay => 'Previous day';

  @override
  String get nextDay => 'Next day';

  @override
  String get goToToday => 'Go to today';

  @override
  String get energy => 'Energy';

  @override
  String get kcalUnit => 'kcal';

  @override
  String consumedOf(String target) {
    return 'of $target kcal';
  }

  @override
  String remainingKcal(String value) {
    return '$value kcal left';
  }

  @override
  String overTargetKcal(String value) {
    return '$value kcal above target';
  }

  @override
  String get noTarget => 'No target set';

  @override
  String energyRingSemantics(String consumed, String target, String status) {
    return 'Energy consumed: $consumed of $target kilocalories. $status';
  }

  @override
  String get macrosTitle => 'Nutrients';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Carbs';

  @override
  String get fat => 'Fat';

  @override
  String get fiber => 'Fiber';

  @override
  String get sugar => 'Sugars';

  @override
  String get saturatedFat => 'Saturated fat';

  @override
  String get sodium => 'Sodium';

  @override
  String macroValue(String value, String target) {
    return '$value / $target g';
  }

  @override
  String macroValueNoTarget(String value) {
    return '$value g';
  }

  @override
  String macroSemantics(String name, String value, String target) {
    return '$name: $value of $target grams';
  }

  @override
  String get incompleteDataHint =>
      'Some foods don\'t report every nutrient; these totals may be somewhat higher.';

  @override
  String get water => 'Water';

  @override
  String waterOf(String total, String target) {
    return '$total of $target ml';
  }

  @override
  String waterTotal(String total) {
    return '$total ml';
  }

  @override
  String addWaterAmount(String amount) {
    return '+$amount ml';
  }

  @override
  String addWaterSemantics(String amount) {
    return 'Add $amount millilitres of water';
  }

  @override
  String waterAdded(String amount) {
    return 'Added $amount ml of water';
  }

  @override
  String get breakfast => 'Breakfast';

  @override
  String get lunch => 'Lunch';

  @override
  String get dinner => 'Dinner';

  @override
  String get snack => 'Snack';

  @override
  String addFoodToMeal(String meal) {
    return 'Add to $meal';
  }

  @override
  String get mealEmpty => 'Nothing logged yet.';

  @override
  String get dayEmptyHint =>
      'Your day is a blank page. Start wherever you like, no pressure.';

  @override
  String get offlineBanner => 'You\'re offline. Showing the last saved data.';

  @override
  String get offlineBannerNoData => 'You\'re offline.';

  @override
  String pendingSync(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries waiting to sync',
      one: '1 entry waiting to sync',
    );
    return '$_temp0';
  }

  @override
  String get entryDeleted => 'Entry deleted';

  @override
  String get entryQueued =>
      'Offline: saved and will sync when you\'re back online.';

  @override
  String entryPortion(String quantity, String portion, String grams) {
    return '$quantity × $portion ($grams g)';
  }

  @override
  String entryGrams(String grams) {
    return '$grams g';
  }

  @override
  String kcalValue(String value) {
    return '$value kcal';
  }

  @override
  String get editEntryHint => 'Tap to edit, swipe to delete';

  @override
  String get navToday => 'Today';

  @override
  String get navWeight => 'Weight';

  @override
  String get navSettings => 'Settings';

  @override
  String get searchTitle => 'Search food';

  @override
  String get searchHint => 'E.g. apple, rice, yogurt';

  @override
  String get searchPrompt => 'Type at least 2 letters to search.';

  @override
  String searchNoResults(String query) {
    return 'No results for “$query”.';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String kcalPer100g(String value) {
    return '$value kcal / 100 g';
  }

  @override
  String get createCustomFood => 'Create custom food';

  @override
  String get loadMore => 'Load more';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get nutrientsPer100g => 'Nutrients per 100 g';

  @override
  String get portionLabel => 'Portion';

  @override
  String get gramsOption => 'Grams';

  @override
  String get quantityLabel => 'Quantity';

  @override
  String get gramsLabel => 'Grams';

  @override
  String get mealLabel => 'Meal';

  @override
  String sourceLabel(String source) {
    return 'Source: $source';
  }

  @override
  String get addToDiary => 'Add to diary';

  @override
  String addedTitle(String meal) {
    return 'Added to $meal';
  }

  @override
  String addedNutrients(String grams) {
    return 'Calculated for $grams g';
  }

  @override
  String get decrease => 'Decrease';

  @override
  String get increase => 'Increase';

  @override
  String get demoDataNote =>
      'Synthetic demo data: these are not real reference values.';

  @override
  String get gramsInvalid => 'Enter an amount greater than 0';

  @override
  String get createFoodTitle => 'New food';

  @override
  String get foodNameLabel => 'Name';

  @override
  String get brandLabel => 'Brand (optional)';

  @override
  String get per100gSection => 'Values per 100 g';

  @override
  String get optionalUnknownHint =>
      'Leave blank what you don\'t know: we\'ll show it as unknown.';

  @override
  String get energyField => 'Energy (kcal)';

  @override
  String get proteinField => 'Protein (g)';

  @override
  String get carbsField => 'Carbs (g)';

  @override
  String get fatField => 'Fat (g)';

  @override
  String get fiberField => 'Fiber (g)';

  @override
  String get sugarField => 'Sugars (g)';

  @override
  String get saturatedFatField => 'Saturated fat (g)';

  @override
  String get sodiumField => 'Sodium (mg)';

  @override
  String get portionSection => 'Usual portion (optional)';

  @override
  String get portionNameField => 'Portion name';

  @override
  String get portionGramsField => 'Portion grams';

  @override
  String get requiredField => 'Required field';

  @override
  String get invalidNumber => 'Enter a valid number';

  @override
  String get createFoodButton => 'Save food';

  @override
  String get editEntryTitle => 'Edit entry';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get weightTitle => 'Weight';

  @override
  String get logTodayWeight => 'Today\'s weight';

  @override
  String get weightSaved => 'Weight saved';

  @override
  String get recentWeights => 'Recent entries';

  @override
  String get weightEmpty =>
      'No weight logged yet. Whenever you like, start with today.';

  @override
  String get weightChartTitle => 'Last 30 days';

  @override
  String weightChartSemantics(int count, String min, String max) {
    return 'Weight chart: $count entries, between $min and $max kg';
  }

  @override
  String weightKgValue(String value) {
    return '$value kg';
  }

  @override
  String get weightNote =>
      'Weight varies day to day; look at the trend, not a single number.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get preferences => 'Preferences';

  @override
  String get haptics => 'Vibrate when adding';

  @override
  String get hapticsHelp => 'A gentle vibration confirms each entry.';

  @override
  String get account => 'Account';

  @override
  String get logout => 'Sign out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountConfirmTitle => 'Delete your account?';

  @override
  String get deleteAccountConfirmBody =>
      'Your account and all your data will be permanently deleted. This can\'t be undone.';

  @override
  String get deleteAccountConfirm => 'Delete permanently';

  @override
  String get about => 'About';

  @override
  String get aboutBody =>
      'Nutri AI helps you log what you eat and drink with clear, judgment-free information. Targets and nutrition values are approximate estimates calculated by our server; some foods don\'t report every nutrient, and in that case we show them as unknown (—).';

  @override
  String get disclaimerTitle => 'Wellness notice';

  @override
  String signedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get aiLogTitle => 'Log with AI';

  @override
  String get aiLogOpen => 'Log with AI';

  @override
  String get aiIntro =>
      'Describe what you ate or take a photo. AI only suggests: you pick the food, adjust grams and confirm. Calories come from the food database, not from the model.';

  @override
  String get aiTextLabel => 'What did you eat?';

  @override
  String get aiTextHint => 'E.g.: rice with chicken and a salad';

  @override
  String get aiAnalyze => 'Analyze';

  @override
  String get aiTakePhoto => 'Camera';

  @override
  String get aiPickPhoto => 'Gallery';

  @override
  String get aiAnalyzing => 'Analyzing…';

  @override
  String get aiSimulatedTitle => 'Simulated result';

  @override
  String get aiSimulatedBody =>
      'No AI provider is connected: these suggestions are demo data. Review them before logging.';

  @override
  String get aiWarningNoFood =>
      'We didn\'t detect food. Try another description or log manually.';

  @override
  String get aiWarningHiddenFat =>
      'There may be oil, butter or sauces you can\'t see. If you used them, add them separately.';

  @override
  String get aiWarningLowQuality =>
      'The image isn\'t very clear; suggestions may be less accurate.';

  @override
  String get aiConfidenceLow => 'Low confidence';

  @override
  String get aiConfidenceMedium => 'Medium confidence';

  @override
  String get aiConfidenceHigh => 'High confidence';

  @override
  String aiRange(String min, String max) {
    return 'Estimated: $min–$max g';
  }

  @override
  String get aiMatchLabel => 'Database food';

  @override
  String get aiGramsLabel => 'Grams';

  @override
  String get aiGramsInvalid => 'Enter between 1 and 5000 g';

  @override
  String get aiNoMatch => 'We couldn\'t find this food in the database.';

  @override
  String get aiSearchManually => 'Search manually';

  @override
  String aiInclude(String label) {
    return 'Include $label';
  }

  @override
  String aiConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Log $count items',
      one: 'Log 1 item',
      zero: 'Pick at least one item',
    );
    return '$_temp0';
  }

  @override
  String aiLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Logged $count items.',
      one: 'Logged 1 item.',
    );
    return '$_temp0';
  }

  @override
  String aiPartialFailure(int done, int total) {
    return 'Logged $done of $total. Review the pending ones and try again.';
  }

  @override
  String get aiPhotoUnavailable => 'We couldn\'t open the camera or gallery.';

  @override
  String get errorAiDailyLimit =>
      'You reached the daily AI analysis limit. You can keep logging manually.';

  @override
  String get errorAiUnavailable =>
      'AI analysis is unavailable right now. Log the meal manually.';

  @override
  String get errorAiTimeout =>
      'The analysis took too long. Try again or log manually.';

  @override
  String get errorAiRefused => 'This content couldn\'t be analyzed.';

  @override
  String get errorUnsupportedImage =>
      'Unsupported image format. Use JPG, PNG or WebP up to 5 MB.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get barcodeOpen => 'Scan barcode';

  @override
  String get barcodeTitle => 'Scan barcode';

  @override
  String get barcodeHint =>
      'Point the camera at the package barcode. If it doesn\'t read, type it in.';

  @override
  String get barcodeCameraSemantics => 'Camera view for scanning barcodes';

  @override
  String get barcodeCameraDenied =>
      'No camera permission. You can enable it in the phone settings or type the code.';

  @override
  String get barcodeCameraUnavailable =>
      'The camera isn\'t available. Type the code instead.';

  @override
  String get barcodeTorchOn => 'Turn on flashlight';

  @override
  String get barcodeTorchOff => 'Turn off flashlight';

  @override
  String get barcodeManualLabel => 'Code (8 to 14 digits)';

  @override
  String get barcodeManualSubmit => 'Look up code';

  @override
  String get barcodeInvalidFormat => 'Enter 8 to 14 digits.';

  @override
  String get barcodeInvalidCheckDigit =>
      'This code isn\'t valid. Check the numbers.';

  @override
  String get barcodeLookingUp => 'Looking up product…';

  @override
  String barcodeCode(String code) {
    return 'Code $code';
  }

  @override
  String get barcodeNotFoundTitle => 'We couldn\'t find this product';

  @override
  String get barcodeNotFoundBody =>
      'You can create it from the label; it will be saved just for you with this code.';

  @override
  String get barcodeCreateFood => 'Create food with this code';

  @override
  String get barcodeScanAgain => 'Scan another';

  @override
  String get barcodeLabel => 'Barcode';

  @override
  String get barcodeSavedWithFood =>
      'Saved with the food so you can find it next time.';

  @override
  String get aiVoiceStart => 'Dictate';

  @override
  String get aiVoiceStop => 'Stop dictation';

  @override
  String get aiVoiceListening =>
      'Listening… say what you ate. Tap ■ to finish.';

  @override
  String get aiVoicePrivacy =>
      'Dictation uses your phone\'s speech recognition (it may be processed on Apple or Google servers). Nutri AI only receives the text, which you can review before analyzing.';

  @override
  String get aiVoiceUnavailable =>
      'We couldn\'t use the microphone. Check the permission in your phone settings or type what you ate.';

  @override
  String get aiVoiceError =>
      'Dictation was interrupted. Try again or type what you ate.';

  @override
  String get recipesOpen => 'My recipes';

  @override
  String get recipesTitle => 'My recipes';

  @override
  String get recipesEmpty =>
      'You haven\'t created recipes yet. Build one from its ingredients and we\'ll calculate it per serving.';

  @override
  String get recipeNew => 'New recipe';

  @override
  String recipeSummaryLine(int servings, String grams, String kcal) {
    String _temp0 = intl.Intl.pluralLogic(
      servings,
      locale: localeName,
      other: '$servings servings',
      one: '1 serving',
    );
    return '$_temp0 of $grams g · $kcal kcal per serving';
  }

  @override
  String get recipeEditTitle => 'Edit recipe';

  @override
  String get recipeNewTitle => 'New recipe';

  @override
  String get recipeNameLabel => 'Recipe name';

  @override
  String get recipeServingsLabel => 'Servings it makes';

  @override
  String get recipeServingsDecrease => 'Fewer servings';

  @override
  String get recipeServingsIncrease => 'More servings';

  @override
  String get recipeCookedWeightLabel => 'Final cooked weight (optional, g)';

  @override
  String get recipeCookedWeightHelp =>
      'If you weigh the finished dish, the per-serving calculation is more accurate (water lost or absorbed changes the weight).';

  @override
  String get recipeIngredientsSection => 'Ingredients';

  @override
  String get recipeIngredientsEmpty => 'Add at least one ingredient.';

  @override
  String get recipeAddIngredient => 'Add ingredient';

  @override
  String recipeRemoveIngredient(String name) {
    return 'Remove $name';
  }

  @override
  String get recipeIngredientGrams => 'Grams';

  @override
  String get recipeGramsInvalid => 'Between 0.01 and 5000 g';

  @override
  String get recipeWeightInvalid => 'Between 1 and 20000 g';

  @override
  String get recipeSave => 'Save recipe';

  @override
  String get recipeSaved => 'Recipe saved.';

  @override
  String get recipeDiscardTitle => 'Discard changes?';

  @override
  String get recipeDiscard => 'Discard';

  @override
  String get ingredientPickerTitle => 'Pick an ingredient';

  @override
  String get ingredientPickerHint =>
      'Search a food (recipes can\'t be ingredients)';

  @override
  String recipeYield(int servings, String grams) {
    String _temp0 = intl.Intl.pluralLogic(
      servings,
      locale: localeName,
      other: '$servings servings',
      one: '1 serving',
    );
    return 'Makes $_temp0 of $grams g';
  }

  @override
  String recipeWeights(String raw, String finalWeight) {
    return 'Raw ingredients: $raw g · Final weight: $finalWeight g';
  }

  @override
  String get recipeWeightCooked => 'weighed cooked';

  @override
  String get recipeWeightRaw => 'raw sum';

  @override
  String recipeIncomplete(String nutrients) {
    return 'Some ingredient doesn\'t report $nutrients. We show it as unknown (—) so we don\'t underestimate; you can replace that ingredient.';
  }

  @override
  String recipePerPortion(String grams) {
    return 'Per serving ($grams g)';
  }

  @override
  String get recipePer100g => 'Per 100 g';

  @override
  String recipeIngredientLine(String grams, String kcal) {
    return '$grams g · $kcal kcal';
  }

  @override
  String recipeLogQuantity(String quantity) {
    return '$quantity servings';
  }

  @override
  String recipeLogButton(String meal) {
    return 'Log to $meal';
  }

  @override
  String get recipeLogged => 'Recipe logged.';

  @override
  String get recipeEdit => 'Edit';

  @override
  String get recipeDelete => 'Delete recipe';

  @override
  String get recipeDeleteConfirmTitle => 'Delete this recipe?';

  @override
  String get recipeDeleteConfirmBody =>
      'What you already logged in your diary is kept.';

  @override
  String get recipeDeleted => 'Recipe deleted.';

  @override
  String get recipeCalcNote =>
      'Calculated on our server from each ingredient\'s data. It\'s an approximate estimate.';

  @override
  String get errorYieldOutOfRange =>
      'The final weight doesn\'t match the ingredients (it must be 0.1 to 4 times the raw weight). Check it or leave it empty.';

  @override
  String get errorNestedRecipe =>
      'A recipe can\'t contain another recipe as an ingredient.';

  @override
  String get errorIngredientNotFound =>
      'Some ingredient is no longer available. Remove it and try again.';

  @override
  String get errorRecipeTooLarge => 'The recipe exceeds 20 kg of ingredients.';

  @override
  String get shoppingTitle => 'Shopping list';

  @override
  String get shoppingAddLabel => 'Add something to the list';

  @override
  String get shoppingAdd => 'Add';

  @override
  String get shoppingLabelRequired => 'Type what you want to buy.';

  @override
  String get shoppingEmpty =>
      'Your list is empty. Add items by hand or add the ingredients of your recipes.';

  @override
  String get shoppingPendingSection => 'To buy';

  @override
  String get shoppingCheckedSection => 'Bought';

  @override
  String get shoppingClearChecked => 'Remove bought items';

  @override
  String shoppingClearCheckedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count bought items from the list?',
      one: 'Remove 1 bought item from the list?',
    );
    return '$_temp0';
  }

  @override
  String get shoppingRemove => 'Remove';

  @override
  String get shoppingItemRemoved => 'Removed from the list.';

  @override
  String get shoppingEditTitle => 'Edit item';

  @override
  String get shoppingLabelField => 'Item';

  @override
  String get shoppingGramsField => 'Amount in grams (optional)';

  @override
  String get shoppingGramsInvalid =>
      'Enter an amount between 0.01 and 100,000 g, or leave it empty.';

  @override
  String shoppingGramsValue(String grams) {
    return '$grams g';
  }

  @override
  String shoppingPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes not synced yet',
      one: '1 change not synced yet',
    );
    return '$_temp0';
  }

  @override
  String get shoppingOffline =>
      'Offline: you are seeing your local copy. Changes are saved and synced when you are back online.';

  @override
  String get shoppingNoData =>
      'Offline. Open the list with internet at least once, or add items now.';

  @override
  String get shoppingDropped =>
      'Some changes could not be saved on the server and were discarded.';

  @override
  String get shoppingFromRecipes => 'Add recipes';

  @override
  String get shoppingFromRecipesTitle => 'Add recipe ingredients';

  @override
  String get shoppingFromRecipesHint =>
      'Choose how many servings you will cook. We add up the grams of each ingredient; if it is already on the list and not bought, it is added there.';

  @override
  String shoppingFromRecipesSubmit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count recipes',
      one: 'Add 1 recipe',
      zero: 'Choose at least one recipe',
    );
    return '$_temp0';
  }

  @override
  String get shoppingFromRecipesDone =>
      'We added the ingredients to your list.';

  @override
  String get shoppingNeedsConnection => 'You need a connection to add recipes.';

  @override
  String get shoppingNoRecipes => 'You have no recipes yet.';

  @override
  String shoppingServings(String servings) {
    return '$servings servings';
  }

  @override
  String get shoppingView => 'View list';

  @override
  String get recipeAddToShopping => 'Add ingredients to the shopping list';

  @override
  String get errorListFull =>
      'Your list reached the 300-item limit. Remove some to continue.';

  @override
  String get navPlan => 'Plan';

  @override
  String get planTitle => 'Weekly plan';

  @override
  String get planPreviousWeek => 'Previous week';

  @override
  String get planNextWeek => 'Next week';

  @override
  String get planThisWeek => 'Go to this week';

  @override
  String planWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String planDayKcal(String kcal) {
    return '$kcal kcal';
  }

  @override
  String planDayKcalOfTarget(String kcal, String target) {
    return '$kcal of $target kcal';
  }

  @override
  String get planDayIncomplete =>
      'Some foods have no calorie data: the total may be higher.';

  @override
  String get planToday => 'Today';

  @override
  String get planEmptyDay => 'Nothing planned.';

  @override
  String get planAdd => 'Add';

  @override
  String planAddSemantics(String date) {
    return 'Add to the plan for $date';
  }

  @override
  String get planLog => 'Log in the diary';

  @override
  String get planLogged => 'Logged';

  @override
  String get planLoggedMessage => 'We logged it in your diary.';

  @override
  String get planEdit => 'Edit';

  @override
  String get planRemove => 'Remove from plan';

  @override
  String get planRemoved => 'Removed from the plan.';

  @override
  String planActions(String food) {
    return 'Actions for $food';
  }

  @override
  String get planEditorNew => 'Plan a meal';

  @override
  String get planEditorEdit => 'Edit plan item';

  @override
  String get planMealField => 'Meal';

  @override
  String get planAmountPortion => 'Portion';

  @override
  String get planAmountGrams => 'Grams';

  @override
  String get planGramsField => 'Amount in grams';

  @override
  String get planGramsInvalid => 'Enter an amount between 0.01 and 5000 g.';

  @override
  String get planQuantityDecrease => 'Less';

  @override
  String get planQuantityIncrease => 'More';

  @override
  String planPortionAmount(String quantity, String portion, String grams) {
    return '$quantity × $portion ($grams g)';
  }

  @override
  String planGramsAmount(String grams) {
    return '$grams g';
  }

  @override
  String planEntryKcal(String kcal) {
    return '$kcal kcal';
  }

  @override
  String get planToShopping => 'Generate shopping list';

  @override
  String get planToShoppingBody =>
      'We add to your shopping list what this week\'s not-yet-logged items need. Recipes are turned into their ingredients.';

  @override
  String get planToShoppingConfirm => 'Generate';

  @override
  String get planToShoppingDone => 'We added the plan to your shopping list.';

  @override
  String get planCalcNote =>
      'Amounts and calories are calculated on our server with each food\'s current data. They are estimates.';

  @override
  String get errorPlanEmpty =>
      'There is nothing planned and not yet logged this week.';

  @override
  String get errorPlanDayFull =>
      'That day already has the maximum of 40 items.';

  @override
  String get errorDateOutOfRange =>
      'That date is outside the allowed range: up to 31 days ago (and, for the plan, up to 120 days ahead).';

  @override
  String get habitsTitle => 'Habits';

  @override
  String get habitsOpen => 'This week\'s habits';

  @override
  String get habitsOpenSubtitle => 'Flexible goals, no streaks to break.';

  @override
  String get habitsChoose => 'Choose habits';

  @override
  String get habitsIntro =>
      'Pick a few habits and how many days a week. Every week starts fresh: no streaks to break and no lost days.';

  @override
  String get habitsEmpty => 'You haven\'t chosen any habits yet.';

  @override
  String get habitLogDay => 'Log what I eat';

  @override
  String get habitLogDayHint =>
      'Marked automatically when you log something in the diary.';

  @override
  String get habitWater => 'Reach my water target';

  @override
  String get habitWaterHint => 'Marked automatically from the water you log.';

  @override
  String get habitFiber => 'Reach my fiber target';

  @override
  String get habitFiberHint =>
      'Marked automatically from your diary. If a food has no fiber data, that day shows as “no data”.';

  @override
  String get habitVegetables => 'Eat vegetables';

  @override
  String get habitVegetablesHint => 'Mark it yourself by tapping the day.';

  @override
  String get habitMovement => 'Move for a while';

  @override
  String get habitMovementHint => 'Mark it yourself by tapping the day.';

  @override
  String get habitUnavailable => 'Complete your profile to get this target.';

  @override
  String habitTargetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days a week',
      one: '1 day a week',
    );
    return '$_temp0';
  }

  @override
  String get habitTargetDecrease => 'Fewer days';

  @override
  String get habitTargetIncrease => 'More days';

  @override
  String habitProgress(int done, int target) {
    return '$done of $target days';
  }

  @override
  String get habitReached => 'Weekly goal reached. Nice!';

  @override
  String get habitInProgress => 'Every day you add counts.';

  @override
  String habitPastWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
      zero: 'no days',
    );
    return 'This week you added $_temp0. Next week starts fresh.';
  }

  @override
  String get habitFutureWeek => 'This week hasn\'t started yet.';

  @override
  String habitDayDone(String day) {
    return '$day: done';
  }

  @override
  String habitDayNotDone(String day) {
    return '$day: not marked';
  }

  @override
  String habitDayPending(String day) {
    return '$day: still possible';
  }

  @override
  String habitDayNoData(String day) {
    return '$day: no data';
  }

  @override
  String habitDayUpcoming(String day) {
    return '$day: upcoming';
  }

  @override
  String get habitDayToggleHint => 'Tap to mark or unmark';

  @override
  String get reminders => 'Reminders';

  @override
  String get remindersHelp =>
      'Gentle nudges on this phone, only if you turn them on.';

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get remindersIntro =>
      'Turn on only the ones that help you. They are scheduled on this phone without sending data to any server, and if you already logged that meal or reached today\'s water, we skip the reminder.';

  @override
  String get remindersPrivacy =>
      'Reminders never show calories or other health data, since they can be seen on a locked phone.';

  @override
  String get remindersInexact =>
      'The system may delay a reminder by a few minutes to save battery.';

  @override
  String get remindersPermissionDenied =>
      'To get reminders, allow Nutri AI notifications in your phone settings.';

  @override
  String get remindersPermissionOff =>
      'Nutri AI notifications are turned off on this phone: reminders will not appear.';

  @override
  String get remindersOpenSettings => 'Open settings';

  @override
  String get remindersChannelName => 'Reminders';

  @override
  String get reminderBreakfast => 'Breakfast';

  @override
  String get reminderLunch => 'Lunch';

  @override
  String get reminderDinner => 'Dinner';

  @override
  String get reminderWater => 'Water';

  @override
  String get reminderHabits => 'Today\'s habits';

  @override
  String reminderAt(String time) {
    return 'Every day at $time';
  }

  @override
  String reminderChangeTime(String name) {
    return 'Change time for $name';
  }

  @override
  String get reminderBodyBreakfast =>
      'Whenever you can, shall we log breakfast?';

  @override
  String get reminderBodyLunch => 'Whenever you can, shall we log lunch?';

  @override
  String get reminderBodyDinner => 'Whenever you can, shall we log dinner?';

  @override
  String get reminderBodyWater =>
      'A glass of water? You can add it in one tap.';

  @override
  String get reminderBodyHabits => 'If you like, check off today\'s habits.';

  @override
  String get navCoach => 'Coach';

  @override
  String get coachTitle => 'Coach';

  @override
  String get coachIntro =>
      'I help with simple ideas and habits based on what you logged in the last 7 days. I\'m not a health professional: I don\'t give diagnoses, diets for medical conditions or calorie numbers.';

  @override
  String get coachPrivacy =>
      'Conversations are not saved and are cleared when you sign out.';

  @override
  String get coachSimulated =>
      'Demo mode: replies are simulated, not from a real AI model.';

  @override
  String get coachStarterWeek => 'How is my week going?';

  @override
  String get coachStarterBreakfast => 'Breakfast ideas';

  @override
  String get coachStarterDinner => 'Quick dinner ideas';

  @override
  String get coachInputHint => 'Type your question';

  @override
  String get coachSend => 'Send';

  @override
  String get coachTyping => 'The coach is typing…';

  @override
  String get coachNewChat => 'New conversation';

  @override
  String coachRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages left today',
      one: '1 message left today',
      zero: 'No messages left today',
    );
    return '$_temp0';
  }

  @override
  String get coachSafetyTitle => 'This is important';

  @override
  String coachSaveMemory(String text) {
    return 'Save to memory: “$text”';
  }

  @override
  String get coachMemorySaved => 'Saved to coach memory';

  @override
  String get coachDismiss => 'No, thanks';

  @override
  String get coachRetry => 'Retry';

  @override
  String coachYouSaid(String text) {
    return 'You: $text';
  }

  @override
  String coachSaid(String text) {
    return 'Coach: $text';
  }

  @override
  String get memoryTitle => 'Coach memory';

  @override
  String get memoryIntro =>
      'If you turn it on, the coach remembers preferences you choose (for example “I\'m vegetarian” or “I train in the mornings”) to give you more useful ideas.';

  @override
  String get memorySwitch => 'Remember my preferences';

  @override
  String get memoryConsentTitle => 'Turn on memory?';

  @override
  String get memoryConsentBody =>
      'Only the notes you add or accept are saved to your account. We don\'t store health data (conditions, medication, allergies) or your conversations. You can delete notes anytime, and turning memory off deletes them all.';

  @override
  String get memoryConsentAccept => 'Turn on';

  @override
  String get memoryDisableTitle => 'Turn off memory?';

  @override
  String get memoryDisableBody =>
      'All saved notes will be deleted. This can\'t be undone.';

  @override
  String get memoryDisableConfirm => 'Turn off and delete';

  @override
  String get memoryAddHint => 'Add a preference';

  @override
  String get memoryAdd => 'Add';

  @override
  String get memoryEmpty => 'No notes yet.';

  @override
  String get memoryDelete => 'Delete note';

  @override
  String get memoryClearAll => 'Delete all notes';

  @override
  String get memoryClearTitle => 'Delete all notes?';

  @override
  String get memoryClearConfirm => 'Delete all';

  @override
  String memoryCount(int count, int max) {
    return '$count of $max notes';
  }

  @override
  String memoryUsage(int used, int limit) {
    return 'You used $used of $limit messages in the last 24 hours.';
  }

  @override
  String get errorCoachDailyLimit =>
      'You reached today\'s coach message limit. You can come back tomorrow.';

  @override
  String get errorMemoryDisabled => 'Turn on coach memory to save notes.';

  @override
  String get errorMemorySensitive =>
      'Health details are not stored in coach memory. You can save preferences, like “I don\'t like fish”.';

  @override
  String get errorMemoryFull =>
      'Coach memory is full. Delete a note to add another.';

  @override
  String get exportData => 'Export my data';

  @override
  String get exportDataHelp =>
      'Download a copy of everything we store about you';

  @override
  String get exportDataTitle => 'Export your data';

  @override
  String get exportDataBody =>
      'We\'ll create a JSON file with your account, profile, meals, water, weight, recipes, plans, habits and coach notes. It includes health data: keep it somewhere safe and share it only with people you choose.';

  @override
  String get exportDataConfirm => 'Export';

  @override
  String get exportDataDone => 'Export ready';

  @override
  String get subscriptionTitle => 'Plan and subscription';

  @override
  String get subscriptionHelp => 'Your plan and daily AI limits';

  @override
  String get planFree => 'Free plan';

  @override
  String get planPremium => 'Premium';

  @override
  String planRenewsOn(String date) {
    return 'Renews on $date';
  }

  @override
  String planEndsOn(String date) {
    return 'Active until $date (won\'t renew)';
  }

  @override
  String planEndedOn(String date) {
    return 'Premium ended on $date';
  }

  @override
  String get planNoExpiry => 'No expiry';

  @override
  String planLimits(int ai, int coach) {
    return 'Per day: $ai AI meal analyses and $coach coach messages.';
  }

  @override
  String get premiumIncludes => 'What Premium includes';

  @override
  String get premiumIncludesBody =>
      'More AI meal analyses and more coach messages per day. Logging meals, water and weight, recipes, plans, habits and exporting your data are always free.';

  @override
  String get purchasesUnavailable =>
      'Purchases aren\'t available in this version of the app.';

  @override
  String get noOffers => 'No plans are available right now.';

  @override
  String get subscribe => 'Subscribe';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get manageInStore =>
      'You can cancel or change your subscription in the store (App Store or Google Play).';

  @override
  String get subscriptionSandbox =>
      'Test environment: purchases use store sandbox accounts and aren\'t charged.';

  @override
  String get subscriptionActivated => 'Done! Premium is active.';

  @override
  String get subscriptionPending =>
      'The store confirmed it. Premium may take a few minutes to activate; open this screen again later.';

  @override
  String get subscriptionBillingIssue =>
      'The store couldn\'t charge the renewal. Update your payment method in the store to keep Premium.';

  @override
  String subscriptionStoreError(String code) {
    return 'The store couldn\'t complete it ($code).';
  }

  @override
  String get deleteAccountSubscriptionNote =>
      'If you have a subscription, cancel it in the store: deleting your account doesn\'t cancel it.';

  @override
  String get healthImportTitle => 'Import weight from Health';

  @override
  String get healthImportHelp =>
      'Bring your weight from Apple Health or Health Connect';

  @override
  String get healthStoreApple => 'Apple Health';

  @override
  String get healthStoreConnect => 'Health Connect';

  @override
  String healthImportIntro(String store) {
    return 'You can bring the weights you already logged in $store so you don\'t enter them twice. You\'ll see the list and choose which ones to import.';
  }

  @override
  String get healthImportPrivacy =>
      'We only ask to read your weight; we don\'t read other data or write anything. Imported values are marked as \"from Health\". You can remove the permission anytime in the system settings.';

  @override
  String get healthUnsupported =>
      'Apple Health and Health Connect aren\'t available on this device.';

  @override
  String get healthNeedsInstall =>
      'To import, install or update Health Connect from Google Play.';

  @override
  String get healthInstall => 'Open Google Play';

  @override
  String healthRead(int days) {
    return 'Read weights from the last $days days';
  }

  @override
  String get healthPermissionDenied =>
      'Permission to read weight wasn\'t granted. You can enable it in Health Connect.';

  @override
  String get healthReadError =>
      'We couldn\'t read your Health data. Please try again.';

  @override
  String healthAlreadyInApp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days already match the app.',
      one: '1 day already matches the app.',
    );
    return '$_temp0';
  }

  @override
  String healthOutOfRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count out-of-range values were skipped.',
      one: '1 out-of-range value was skipped.',
    );
    return '$_temp0';
  }

  @override
  String get healthNothingNew => 'There are no new weights to import.';

  @override
  String get healthNothingNewApple =>
      'There are no new weights to import. If you didn\'t grant permission, enable it in Settings › Health › Data Access.';

  @override
  String healthReplaces(String value) {
    return 'Replaces $value logged in the app';
  }

  @override
  String healthImportSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count weights',
      one: 'Import 1 weight',
      zero: 'Choose days to import',
    );
    return '$_temp0';
  }

  @override
  String healthImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count weights.',
      one: 'Imported 1 weight.',
    );
    return '$_temp0';
  }

  @override
  String healthImportedPartial(int done, int failed) {
    return 'Imported $done; $failed couldn\'t be saved. Please try again.';
  }

  @override
  String get weightFromHealth => 'From Health';
}
