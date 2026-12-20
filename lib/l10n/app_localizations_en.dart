// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Kesta';

  @override
  String get navHome => 'Home';

  @override
  String get navAnalytics => 'Analytics';

  @override
  String get navSettings => 'Settings';

  @override
  String get navScanReceipt => 'Scan receipt with AI';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionClose => 'Close';

  @override
  String get actionSave => 'Save';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionBack => 'Back';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionNext => 'Next';

  @override
  String get actionPrevious => 'Previous';

  @override
  String get actionSend => 'Send';

  @override
  String get actionConfirm => 'Confirm';

  @override
  String get actionEdit => 'Edit';

  @override
  String get catAll => 'All';

  @override
  String get catAllFem => 'All';

  @override
  String get catSupermarket => 'Supermarket';

  @override
  String get catRestaurant => 'Dining & Cafés';

  @override
  String get catShopping => 'Shopping & Home';

  @override
  String get catFuel => 'Fuel & Transit';

  @override
  String get catHealth => 'Health & Pharmacy';

  @override
  String get catServices => 'Bills & Services';

  @override
  String get catOther => 'Other Expenses';

  @override
  String get catShortSupermarket => 'Supermarket';

  @override
  String get catShortRestaurant => 'Dining';

  @override
  String get catShortShopping => 'Shopping';

  @override
  String get catShortFuel => 'Fuel';

  @override
  String get catShortHealth => 'Health';

  @override
  String get catShortServices => 'Services';

  @override
  String get catShortOther => 'Other';

  @override
  String get offlineChip => 'Offline Mode';

  @override
  String get offlineSnackbar =>
      'No internet connection. Your saved receipts remain available offline.';

  @override
  String get onlineRestoredSnackbar =>
      'Connection restored. Syncing your receipts...';

  @override
  String get offlineBannerTitle => 'Offline Mode Active';

  @override
  String get offlineBannerSubtitle =>
      'Receipts are saved locally on this device and will sync when online.';

  @override
  String get offlineScanError =>
      'You need an internet connection to scan receipts with AI. You can enter the receipt manually instead.';

  @override
  String get authSignInTitle => 'Sign In';

  @override
  String get authSignUpTitle => 'Create Account';

  @override
  String get authSubtitleSignIn =>
      'Your grocery basket under control: unlimited AI smart scans, store price tracking & instant VAT.';

  @override
  String get authSubtitleSignUp =>
      'Create your account to save your receipts in the cloud and sync across all your devices.';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueWithApple => 'Continue with Apple';

  @override
  String get authOrWithEmail => 'or with your email';

  @override
  String get authFullNameLabel => 'Full Name';

  @override
  String get authFullNameHint => 'e.g. Alex Rivera';

  @override
  String get authEmailLabel => 'Email address';

  @override
  String get authEmailHint => 'you@email.com';

  @override
  String get authPasswordLabel => 'Password (min. 6 characters)';

  @override
  String get authConfirmPasswordLabel => 'Confirm Password';

  @override
  String get authTermsNotice =>
      'By signing up, you accept Kesta\'s Terms of Service and Privacy Policy.';

  @override
  String get authSignInButton => 'Sign In';

  @override
  String get authSignUpButton => 'Sign Up for Kesta';

  @override
  String get authSwitchToSignUp => 'Don\'t have an account? Sign up for free';

  @override
  String get authSwitchToSignIn => 'Already have an account? Sign in here';

  @override
  String get authPasswordsDoNotMatch => 'Passwords do not match.';

  @override
  String get authPasswordTooShort => 'Password must be at least 6 characters.';

  @override
  String get authInvalidCredentials =>
      'Invalid credentials or unregistered user. Please sign up if you do not have an account.';

  @override
  String get authLoadingVerifying => 'Verifying your account...';

  @override
  String get authLoadingSyncing => 'Syncing your receipts...';

  @override
  String get authLoadingPreparing => 'Preparing your workspace...';

  @override
  String get authLoadingSubtitle => 'Connecting securely to Kesta';

  @override
  String get authVerifyEmailTitle => 'Check your inbox';

  @override
  String authVerifyEmailBody(String email) {
    return 'We sent a confirmation link to $email. Tap the link on this device to verify your account and open Kesta automatically.';
  }

  @override
  String get authVerifyEmailHint =>
      'If you don\'t see it within a minute, check your spam folder.';

  @override
  String get authVerifyGoToSignIn => 'Go to Sign In';

  @override
  String get authVerifyResend => 'Resend confirmation email';

  @override
  String get authVerifyResentSuccess =>
      'Confirmation email resent. Check your inbox.';

  @override
  String get authCallbackInvalidLink =>
      'The confirmation link is invalid or has expired. Please sign in or request a new email.';

  @override
  String get errAuthInvalidOtp =>
      'The 6-digit code is invalid or has expired. Check your email or request a new one.';

  @override
  String get errAuthSessionExpired =>
      'Your session has expired. Please sign in again to keep syncing your receipts.';

  @override
  String get authForgotPasswordLink => 'Forgot your password?';

  @override
  String get authForgotPasswordTitle => 'Reset your password';

  @override
  String get authForgotPasswordSubtitle =>
      'Enter your email address and we\'ll send you a link and a 6-digit code to create a new password.';

  @override
  String get authForgotPasswordButton => 'Send link & code';

  @override
  String get authForgotPasswordBackToSignIn => 'Back to Sign In';

  @override
  String get authVerifyOtpSectionLabel =>
      'Opened the email on a PC or another device? Enter the 6-digit code:';

  @override
  String get authVerifyOtpButton => 'Verify code';

  @override
  String get authRecoveryEmailTitle => 'Check your inbox';

  @override
  String authRecoveryEmailBody(String email) {
    return 'If an account exists for $email, we sent a link and a 6-digit code. Tap the link on this phone or enter the code below.';
  }

  @override
  String get authResetPasswordTitle => 'Create new password';

  @override
  String get authResetPasswordSubtitle =>
      'Enter a new secure password for your Kesta account.';

  @override
  String get authResetPasswordNewLabel => 'New password (min. 6 characters)';

  @override
  String get authResetPasswordConfirmLabel => 'Confirm new password';

  @override
  String get authResetPasswordButton => 'Save & Sign In';

  @override
  String get errNetworkOffline =>
      'No internet connection. Check your network and try again.';

  @override
  String get errAuthOffline =>
      'Unable to sign in or create an account because there is no internet connection. Please connect and try again.';

  @override
  String get errAuthGoogleCancelled => 'Google sign-in was cancelled.';

  @override
  String get errAuthGoogleUnavailable =>
      'Could not complete Google sign-in. Please try again later.';

  @override
  String get errAuthInvalidEmail => 'Please enter a valid email address.';

  @override
  String get errAuthConfirmEmail =>
      'Account created. Check your email to confirm it before signing in.';

  @override
  String get errAuthEmailAlreadyRegistered =>
      'This email is already registered in Kesta. Please sign in instead.';

  @override
  String get errAuthRateLimited =>
      'Too many attempts in a short time. Please wait a few seconds and try again.';

  @override
  String get errAuthGeneric => 'Could not sign in right now. Please try again.';

  @override
  String get errServerTimeout => 'The connection timed out. Please try again.';

  @override
  String get errServerUnavailable =>
      'The service is temporarily unavailable. Please try again in a moment.';

  @override
  String get errScanImageUnreadable =>
      'Could not read the receipt clearly enough. Move closer to the items and try again.';

  @override
  String get errAccountDeleteFailed =>
      'Could not delete your account on the server. Check your connection and try again.';

  @override
  String get errMerchantRequired => 'Merchant name is required.';

  @override
  String get errItemsRequired => 'The receipt must include at least one item.';

  @override
  String get errBudgetLimitInvalid =>
      'The monthly limit must be greater than 0.';

  @override
  String get errReceiptNotFound => 'The requested receipt could not be found.';

  @override
  String get errReceiptDuplicate => 'This receipt has already been registered.';

  @override
  String get errUnknown => 'An unexpected error occurred. Please try again.';

  @override
  String get homeWelcomeBack => 'Welcome back,';

  @override
  String get homeTotalSpentLabel => 'Total spent in receipts';

  @override
  String homeReceiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipts',
      one: '1 receipt',
    );
    return '$_temp0';
  }

  @override
  String homeProductCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get homeSearchTooltip => 'Search receipts';

  @override
  String get homeSettingsTooltip => 'Settings';

  @override
  String get homeEmptyTitle => 'Your basket is empty';

  @override
  String get homeEmptySubtitle =>
      'Scan your first receipt with the center button to extract your items with AI.';

  @override
  String get homeCategoryEmptyTitle => 'No receipts in this category';

  @override
  String get homeViewAllReceipts => 'View all receipts';

  @override
  String get homeDeleteTicketTitle => 'Delete receipt';

  @override
  String homeDeleteTicketConfirm(String merchant) {
    return 'Are you sure you want to delete the receipt from $merchant?';
  }

  @override
  String get homeViewDetails => 'View receipt details';

  @override
  String get homeDeleteTicketAction => 'Delete receipt';

  @override
  String get homeRecentReceipts => 'Recent receipts';

  @override
  String get addModalTitle => 'Add Receipt';

  @override
  String get addModalSubtitle =>
      'Choose how you want to register your purchase';

  @override
  String get addModalScanCamera => 'Scan with camera';

  @override
  String get addModalScanCameraDesc => 'Auto-crop & AI extraction in seconds';

  @override
  String get addModalPickGallery => 'Choose from gallery';

  @override
  String get addModalPickGalleryDesc => 'Import a saved photo of your receipt';

  @override
  String get addModalImportFile => 'Import PDF or image';

  @override
  String get addModalImportFileDesc => 'Digital invoices and e-receipts';

  @override
  String get addModalManualEntry => 'Manual entry';

  @override
  String get addModalManualEntryDesc => 'Create a blank receipt and add items';

  @override
  String get aiScanningTitle => 'Reading receipt with AI';

  @override
  String get aiScanningSubtitle => 'Analyzing image and detecting items...';

  @override
  String get aiScanningPdfTitle => 'Extracting receipt from PDF';

  @override
  String get aiScanningPdfSubtitle =>
      'Processing PDF document and extracting lines...';

  @override
  String get aiScanningTip => 'This usually takes a few seconds';

  @override
  String get aiScanErrorTitle => 'Could not read the receipt';

  @override
  String get aiScanErrorDefault =>
      'We couldn\'t extract the items clearly. Try getting closer to the receipt in good lighting.';

  @override
  String get aiScanTip1 => 'Lay the receipt flat on a dark surface';

  @override
  String get aiScanTip2 => 'Make sure all prices and text are in focus';

  @override
  String get aiScanTip3 => 'Avoid shadows or glare on thermal paper';

  @override
  String get aiScanRetryCamera => 'Retry with camera';

  @override
  String get aiScanRetryGallery => 'Choose another photo';

  @override
  String get aiScanManualFallback => 'Enter manually';

  @override
  String get scannerCloseTooltip => 'Close scanner';

  @override
  String get scannerFlashTooltip => 'Toggle flash';

  @override
  String get scannerPlaceDocumentHint => 'Place the receipt inside the frame';

  @override
  String get scannerAutoLabel => 'Auto';

  @override
  String get scannerManualLabel => 'Manual';

  @override
  String get scannerGalleryTooltip => 'Open gallery';

  @override
  String get scannerCaptureTooltip => 'Capture receipt';

  @override
  String get scannerManualEntryTooltip => 'Manual entry';

  @override
  String get scannerProcessError => 'Could not process the scanned image.';

  @override
  String get scannerCameraError => 'Could not access the camera.';

  @override
  String get scannerGalleryError => 'Could not open image from gallery.';

  @override
  String get reviewTitle => 'Edit Receipt';

  @override
  String get reviewConfirmTooltip => 'Confirm and save to Kesta';

  @override
  String get reviewNoDraft => 'No active draft.';

  @override
  String get reviewMerchantLabel => 'Store / Merchant';

  @override
  String get reviewDateLabel => 'Date (MM/DD/YYYY)';

  @override
  String get reviewPickDateTooltip => 'Pick date';

  @override
  String get reviewCategoryLabel => 'Category';

  @override
  String get reviewCategorySheetTitle => 'Select category';

  @override
  String get reviewDeductibleTitle =>
      'Tax-deductible expense (VAT / Income Tax)';

  @override
  String get reviewDeductibleSubtitle =>
      'Include when exporting deductible receipts to CSV';

  @override
  String get reviewTicketTotalLabel => 'Receipt total';

  @override
  String get reviewProductsHeader => 'Items';

  @override
  String get reviewItemNameLabel => 'Name';

  @override
  String get reviewItemQtyLabel => 'Quantity';

  @override
  String get reviewItemUnitPriceLabel => 'Unit price';

  @override
  String get reviewItemWeightLabel => 'Weight (kg)';

  @override
  String get reviewItemPricePerKgLabel => 'Price per kg';

  @override
  String get reviewItemTotalPriceLabel => 'Total price';

  @override
  String get reviewRecalculate => 'Recalculate';

  @override
  String reviewDeleteItemTooltip(int index) {
    return 'Remove item #$index';
  }

  @override
  String get reviewErrMerchantEmpty => 'Please enter the store name.';

  @override
  String get reviewErrDateInvalid => 'Please enter a valid date (MM/DD/YYYY).';

  @override
  String get reviewErrNoItems => 'Add at least one item to the receipt.';

  @override
  String get reviewErrSaveFailed => 'Could not save the receipt.';

  @override
  String get detailsTitle => 'Receipt Details';

  @override
  String get detailsNotFound => 'Receipt not found.';

  @override
  String get detailsEditTooltip => 'Edit receipt lines';

  @override
  String get detailsDeleteTooltip => 'Delete receipt';

  @override
  String get detailsDeductibleBadge =>
      'Tax-deductible expense (VAT / Income Tax)';

  @override
  String get detailsPhotoTitle => 'Scanned physical receipt';

  @override
  String get detailsPhotoTapHint => 'Tap to zoom';

  @override
  String get detailsProductsHeader => 'Items';

  @override
  String get detailsProductsHint =>
      'Tap any item to compare its price across stores';

  @override
  String detailsQuantityLabel(String qty) {
    return 'Quantity: $qty';
  }

  @override
  String get detailsVatHeader => 'VAT Breakdown';

  @override
  String detailsVatRate(int rate) {
    return 'VAT $rate%';
  }

  @override
  String detailsVatLine(String vat, String net) {
    return 'Tax: $vat (Base: $net)';
  }

  @override
  String get searchHint => 'Search store or product...';

  @override
  String get searchFilterTooltip => 'Filter by category';

  @override
  String get searchFilterTitle => 'Filter by category';

  @override
  String get searchEmptyTitle => 'No matching receipts';

  @override
  String get searchEmptySubtitle =>
      'Try another store, product, or clear the active filter.';

  @override
  String get searchClearFilter => 'Clear filter';

  @override
  String get analyticsTitle => 'Analytics';

  @override
  String get analyticsBudgetsTooltip => 'Configure budgets';

  @override
  String get analyticsPeriodMonth => 'This month';

  @override
  String get analyticsPeriodYear => 'This year';

  @override
  String get analyticsPeriodAll => 'All time';

  @override
  String get analyticsFullHistory => 'Full History';

  @override
  String analyticsYearLabel(int year) {
    return 'Year $year';
  }

  @override
  String get analyticsSelectMonthTitle => 'Select month';

  @override
  String get analyticsKpiTickets => 'Receipts';

  @override
  String get analyticsKpiTotal => 'Total spent';

  @override
  String get analyticsKpiAvg => 'Average';

  @override
  String get analyticsStoresHeader => 'Stores';

  @override
  String get analyticsMostVisited => 'Most visited store';

  @override
  String get analyticsMostExpensive => 'Most expensive store';

  @override
  String analyticsVisitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
    );
    return '$_temp0';
  }

  @override
  String get analyticsByMonthHeader => 'Monthly spending';

  @override
  String get analyticsByCategoryHeader => 'Spending by category';

  @override
  String get analyticsEmptyTitle => 'No data for this period';

  @override
  String get analyticsEmptySubtitle =>
      'Scan or add a receipt to see your spending breakdown.';

  @override
  String get analyticsBudgetsCardTitle => 'Monthly Budgets & Alerts';

  @override
  String get analyticsBudgetsCardSubtitle => 'Set spending limits per category';

  @override
  String get priceHistoryTitle => 'Price Comparator';

  @override
  String get priceHistoryEmpty =>
      'No price history available for this product.';

  @override
  String get priceHistoryMin => 'Lowest';

  @override
  String get priceHistoryLast => 'Latest';

  @override
  String get priceHistoryMax => 'Highest';

  @override
  String get priceHistoryAlertTitle => 'Price drop alert';

  @override
  String get priceHistoryAlertSubtitle =>
      'Notify when it costs less at any store';

  @override
  String get priceHistoryByStoreHeader => 'Store price log';

  @override
  String get priceHistoryNoRecords => 'No purchase records yet.';

  @override
  String get budgetsTitle => 'Budgets & Alerts';

  @override
  String get budgetsEmptyTitle => 'No budgets configured';

  @override
  String get budgetsEmptySubtitle =>
      'Your monthly spending limits will appear here.';

  @override
  String get budgetsGlobalLabel => 'Global Monthly Budget';

  @override
  String budgetsEditTooltip(String category) {
    return 'Edit limit for $category';
  }

  @override
  String budgetsEditDialogTitle(String category) {
    return 'Limit for $category';
  }

  @override
  String budgetsLimitInputLabel(String currency) {
    return 'Monthly limit ($currency)';
  }

  @override
  String get budgetsLimitInvalidError => 'Enter an amount greater than 0.';

  @override
  String budgetsSpentOfLimit(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String get budgetsOverBudget => 'Over budget';

  @override
  String get budgetsNearLimit => 'Near limit';

  @override
  String get budgetsOnTrack => 'On track';

  @override
  String get settingsTitle => 'Settings & Export';

  @override
  String get settingsFreemiumBadge => 'Freemium';

  @override
  String get settingsAiScannerTitle => 'AI Smart Scanner';

  @override
  String get settingsAiScannerDesc =>
      'Kesta extracts and catalogs your receipts with computer vision: store, date, item breakdown & VAT details.';

  @override
  String get settingsUnlimitedScannerTitle => 'Smart scanning with AI';

  @override
  String get settingsUnlimitedScannerDesc =>
      'Receipt extraction powered by computer vision & generative AI';

  @override
  String get settingsPreferencesTitle => 'Preferences';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeSystem => 'Auto';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsCurrencyLabel => 'Main Currency';

  @override
  String get settingsAccountingExportTitle => 'Accounting Export (Freelance)';

  @override
  String get settingsAccountingExportDesc =>
      'Generates a CSV file with taxable base, VAT breakdown, and totals.';

  @override
  String get settingsDeductibleOnlyLabel => 'Only tax-deductible receipts';

  @override
  String get settingsDownloadCsvButton => 'Download CSV book with VAT';

  @override
  String get settingsCsvReadyTitle => 'CSV Export Ready';

  @override
  String get settingsCsvExportError => 'Could not generate the CSV export.';

  @override
  String get settingsHelpAndLegalTitle => 'Help & Legal';

  @override
  String get settingsPrivacyTitle => 'Privacy Policy';

  @override
  String get settingsPrivacySubtitle =>
      'How your data & receipts are processed';

  @override
  String get settingsEulaTitle => 'EULA';

  @override
  String get settingsEulaSubtitle => 'End-User License Agreement';

  @override
  String get settingsContactTitle => 'Contact Us';

  @override
  String get settingsContactSubtitle => 'Questions, feedback, or support';

  @override
  String get settingsTutorialTitle => 'View Tutorial';

  @override
  String get settingsTutorialSubtitle => 'Step-by-step walkthrough of features';

  @override
  String get settingsRateAppTitle => 'Rate the App';

  @override
  String get settingsRateDialogTitle => 'Enjoying Kesta?';

  @override
  String get settingsRateDialogDesc =>
      'Your rating helps us keep improving the AI scanner and adding new features.';

  @override
  String get settingsRateThanks => 'Thanks for rating Kesta!';

  @override
  String get settingsSignOut => 'Sign Out';

  @override
  String get settingsSignOutConfirmTitle => 'Sign out?';

  @override
  String get settingsSignOutConfirmDesc =>
      'You will need to sign in again to access your synced receipts.';

  @override
  String get settingsDeleteAccountTitle => 'Delete account and data';

  @override
  String get settingsDeleteAccountDialogTitle => 'Permanently delete account';

  @override
  String get settingsDeleteAccountDialogDesc =>
      'We will immediately delete your account and all receipts both in the cloud and on this device. No trace remains.';

  @override
  String get settingsDeleteAccountConfirm => 'Delete account';

  @override
  String get contactModalTitle => 'Contact Us';

  @override
  String get contactModalDesc =>
      'Have questions, suggestions, or found an issue? We are here to help.';

  @override
  String get contactOpenMailApp => 'Open mail app';

  @override
  String get contactMailCopiedFallback =>
      'Could not open the mail app. Support email copied to clipboard.';

  @override
  String get tutorialStep1Tag => 'STEP 1 OF 4';

  @override
  String get tutorialStep1Title => 'Scan any receipt in seconds';

  @override
  String get tutorialStep1Desc =>
      'Point your camera or upload a photo/PDF. Kesta AI automatically reads the store, date, every item, weights and VAT.';

  @override
  String get tutorialStep2Tag => 'STEP 2 OF 4';

  @override
  String get tutorialStep2Title => 'Compare prices across stores';

  @override
  String get tutorialStep2Desc =>
      'Tap any product inside a saved receipt to see its historical price evolution and find where it is cheapest.';

  @override
  String get tutorialStep3Tag => 'STEP 3 OF 4';

  @override
  String get tutorialStep3Title => 'Budgets, Analytics & VAT CSV';

  @override
  String get tutorialStep3Desc =>
      'Track monthly spending by category, set budget alerts, mark deductible expenses and export CSV books for accounting.';

  @override
  String get tutorialStep4Tag => 'YOUR FIRST STEP';

  @override
  String get tutorialStep4Title => 'Ready to take control?';

  @override
  String get tutorialStep4Desc =>
      'Scan your first receipt now or add one manually to start building your smart price history.';

  @override
  String get tutorialStartScanning => 'Scan my first receipt';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingGotIt => 'Got it';

  @override
  String get onboardingPlayDemo => 'Play';

  @override
  String get onboardingPauseDemo => 'Pause';

  @override
  String get onboardingSlide1Title => 'Scan any receipt in 1 tap';

  @override
  String get onboardingSlide1Desc =>
      'Tap the center button, point at your receipt and AI extracts store, items, weights and VAT.';

  @override
  String get onboardingSlide1Scene1 => '1 · Tap scan button';

  @override
  String get onboardingSlide1Scene2 => '2 · AI reading receipt';

  @override
  String get onboardingSlide1Scene3 => '3 · Saved in Kesta!';

  @override
  String get onboardingSlide2Title => 'Filter spending in a tap';

  @override
  String get onboardingSlide2Desc =>
      'Every receipt gets its category and icon. Tap Fuel, Supermarket or Services to filter instantly.';

  @override
  String get onboardingSlide2Scene1 => '1 · Tap Fuel';

  @override
  String get onboardingSlide2Scene2 => '2 · Tap Supermarket';

  @override
  String get onboardingSlide2Scene3 => '3 · Tap Services';

  @override
  String get onboardingSlide3Title => 'Find the lowest price';

  @override
  String get onboardingSlide3Desc =>
      'Tap any item inside a receipt to compare its price per kg across stores and save.';

  @override
  String get onboardingSlide3Scene1 => '1 · Tap \"BANANA\"';

  @override
  String get onboardingSlide3Scene2 => '2 · Comparing stores';

  @override
  String get onboardingSlide3Scene3 => '3 · 11% cheaper at DIA';

  @override
  String get onboardingSlide4Title => 'Budgets & VAT CSV export';

  @override
  String get onboardingSlide4Desc =>
      'Mark expenses as tax-deductible, track monthly limits and export clean CSV books.';

  @override
  String get onboardingSlide4Scene1 => '1 · Mark deductible';

  @override
  String get onboardingSlide4Scene2 => '2 · Budget updated';

  @override
  String get onboardingSlide4Scene3 => '3 · VAT CSV ready';

  @override
  String get recurringTitle => 'Recurring Expenses';

  @override
  String get recurringTooltip => 'Recurring expenses';

  @override
  String get recurringAddTooltip => 'Add recurring expense';

  @override
  String get recurringAddAction => 'Add recurring expense';

  @override
  String get recurringMonthlyTotalLabel => 'Fixed monthly total';

  @override
  String recurringActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active expenses',
      one: '1 active expense',
      zero: 'No active expenses',
    );
    return '$_temp0';
  }

  @override
  String get recurringEmptyTitle => 'No recurring expenses';

  @override
  String get recurringEmptySubtitle =>
      'Add your subscriptions, rent, or fixed bills to record them automatically every month.';

  @override
  String recurringDayOfMonthSubtitle(int day) {
    return 'Recorded on day $day of each month';
  }

  @override
  String recurringPausedSubtitle(int day) {
    return 'Paused · Day $day of each month';
  }

  @override
  String recurringEditTooltip(String name) {
    return 'Edit $name';
  }

  @override
  String recurringToggleTooltip(String name) {
    return 'Toggle $name active state';
  }

  @override
  String get recurringCreateDialogTitle => 'New recurring expense';

  @override
  String get recurringEditDialogTitle => 'Edit recurring expense';

  @override
  String get recurringNameLabel => 'Expense name';

  @override
  String get recurringNameHint => 'e.g. Rent, Gym, Internet...';

  @override
  String recurringAmountLabel(String currency) {
    return 'Monthly amount ($currency)';
  }

  @override
  String get recurringDayLabel => 'Billing day (1-31)';

  @override
  String get recurringDeductibleLabel => 'Tax-deductible';

  @override
  String get recurringDeductibleSubtitle =>
      'Include when exporting deductible receipts';

  @override
  String get recurringEditNote =>
      'Changes will apply starting this month without altering past months.';

  @override
  String get recurringErrNameEmpty => 'Please enter a name for the expense.';

  @override
  String get recurringErrAmountInvalid => 'Enter an amount greater than 0.';

  @override
  String get recurringErrDayInvalid => 'Enter a valid day between 1 and 31.';

  @override
  String get recurringSaveError => 'Could not save the recurring expense.';

  @override
  String get recurringBadgeShort => 'Fixed';

  @override
  String get reviewRecurringTitle => 'Monthly recurring expense';

  @override
  String reviewRecurringSubtitle(int day) {
    return 'Will be recorded automatically on day $day of each month';
  }

  @override
  String recurringDetailsBadge(int day) {
    return 'Monthly recurring · Day $day';
  }

  @override
  String get recurringManageAction => 'Manage recurring';

  @override
  String get updateAvailableTitle => 'New update available';

  @override
  String updateVersionTransition(String current, String latest) {
    return 'v$current → v$latest';
  }

  @override
  String get updateReleaseNotesLabel => 'What\'s new';

  @override
  String get updateDefaultNotes =>
      'Performance improvements, stability fixes, and new features.';

  @override
  String get updateActionNow => 'Update now';

  @override
  String get updateActionLater => 'Later';

  @override
  String get updateActionOpenGithub => 'Open on GitHub';

  @override
  String get updateActionInstallAgain => 'Install APK';

  @override
  String get updateDownloading => 'Downloading update...';

  @override
  String get updatePermissionNeeded =>
      'Enable \'Allow from this source\' in Settings and tap \'Install APK\' to finish updating.';

  @override
  String get updateDownloadError =>
      'Could not download the update. You can open GitHub to download it manually.';

  @override
  String get settingsCheckUpdatesTitle => 'Check for updates';

  @override
  String get settingsCheckUpdatesSubtitle =>
      'Check if a newer version is available on GitHub';

  @override
  String get settingsUpToDateSnackbar =>
      'You already have the latest version of Kesta.';

  @override
  String get settingsUpdateCheckError =>
      'Could not check for updates. Check your connection.';
}
