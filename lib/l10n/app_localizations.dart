import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Kesta'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get navAnalytics;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navScanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan receipt with AI'**
  String get navScanReceipt;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// No description provided for @actionNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get actionNext;

  /// No description provided for @actionPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get actionPrevious;

  /// No description provided for @actionSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get actionSend;

  /// No description provided for @actionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get actionConfirm;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @catAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get catAll;

  /// No description provided for @catAllFem.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get catAllFem;

  /// No description provided for @catSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get catSupermarket;

  /// No description provided for @catRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Dining & Cafés'**
  String get catRestaurant;

  /// No description provided for @catShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping & Home'**
  String get catShopping;

  /// No description provided for @catFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel & Transit'**
  String get catFuel;

  /// No description provided for @catHealth.
  ///
  /// In en, this message translates to:
  /// **'Health & Pharmacy'**
  String get catHealth;

  /// No description provided for @catServices.
  ///
  /// In en, this message translates to:
  /// **'Bills & Services'**
  String get catServices;

  /// No description provided for @catOther.
  ///
  /// In en, this message translates to:
  /// **'Other Expenses'**
  String get catOther;

  /// No description provided for @catShortSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get catShortSupermarket;

  /// No description provided for @catShortRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Dining'**
  String get catShortRestaurant;

  /// No description provided for @catShortShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get catShortShopping;

  /// No description provided for @catShortFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get catShortFuel;

  /// No description provided for @catShortHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get catShortHealth;

  /// No description provided for @catShortServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get catShortServices;

  /// No description provided for @catShortOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catShortOther;

  /// No description provided for @offlineChip.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get offlineChip;

  /// No description provided for @offlineSnackbar.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Your saved receipts remain available offline.'**
  String get offlineSnackbar;

  /// No description provided for @onlineRestoredSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Connection restored. Syncing your receipts...'**
  String get onlineRestoredSnackbar;

  /// No description provided for @offlineBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode Active'**
  String get offlineBannerTitle;

  /// No description provided for @offlineBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Receipts are saved locally on this device and will sync when online.'**
  String get offlineBannerSubtitle;

  /// No description provided for @offlineScanError.
  ///
  /// In en, this message translates to:
  /// **'You need an internet connection to scan receipts with AI. You can enter the receipt manually instead.'**
  String get offlineScanError;

  /// No description provided for @authSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInTitle;

  /// No description provided for @authSignUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authSignUpTitle;

  /// No description provided for @authSubtitleSignIn.
  ///
  /// In en, this message translates to:
  /// **'Your grocery basket under control: unlimited AI smart scans, store price tracking & instant VAT.'**
  String get authSubtitleSignIn;

  /// No description provided for @authSubtitleSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create your account to save your receipts in the cloud and sync across all your devices.'**
  String get authSubtitleSignUp;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get authContinueWithApple;

  /// No description provided for @authOrWithEmail.
  ///
  /// In en, this message translates to:
  /// **'or with your email'**
  String get authOrWithEmail;

  /// No description provided for @authFullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get authFullNameLabel;

  /// No description provided for @authFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Alex Rivera'**
  String get authFullNameHint;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get authEmailLabel;

  /// No description provided for @authEmailHint.
  ///
  /// In en, this message translates to:
  /// **'you@email.com'**
  String get authEmailHint;

  /// No description provided for @authPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password (min. 6 characters)'**
  String get authPasswordLabel;

  /// No description provided for @authConfirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPasswordLabel;

  /// No description provided for @authTermsNotice.
  ///
  /// In en, this message translates to:
  /// **'By signing up, you accept Kesta\'s Terms of Service and Privacy Policy.'**
  String get authTermsNotice;

  /// No description provided for @authSignInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInButton;

  /// No description provided for @authSignUpButton.
  ///
  /// In en, this message translates to:
  /// **'Sign Up for Kesta'**
  String get authSignUpButton;

  /// No description provided for @authSwitchToSignUp.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Sign up for free'**
  String get authSwitchToSignUp;

  /// No description provided for @authSwitchToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in here'**
  String get authSwitchToSignIn;

  /// No description provided for @authPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authPasswordsDoNotMatch;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get authPasswordTooShort;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid credentials or unregistered user. Please sign up if you do not have an account.'**
  String get authInvalidCredentials;

  /// No description provided for @authLoadingVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying your account...'**
  String get authLoadingVerifying;

  /// No description provided for @authLoadingSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing your receipts...'**
  String get authLoadingSyncing;

  /// No description provided for @authLoadingPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing your workspace...'**
  String get authLoadingPreparing;

  /// No description provided for @authLoadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connecting securely to Kesta'**
  String get authLoadingSubtitle;

  /// No description provided for @authVerifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get authVerifyEmailTitle;

  /// No description provided for @authVerifyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to {email}. Tap the link on this device to verify your account and open Kesta automatically.'**
  String authVerifyEmailBody(String email);

  /// No description provided for @authVerifyEmailHint.
  ///
  /// In en, this message translates to:
  /// **'If you don\'t see it within a minute, check your spam folder.'**
  String get authVerifyEmailHint;

  /// No description provided for @authVerifyGoToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Go to Sign In'**
  String get authVerifyGoToSignIn;

  /// No description provided for @authVerifyResend.
  ///
  /// In en, this message translates to:
  /// **'Resend confirmation email'**
  String get authVerifyResend;

  /// No description provided for @authVerifyResentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Confirmation email resent. Check your inbox.'**
  String get authVerifyResentSuccess;

  /// No description provided for @authCallbackInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'The confirmation link is invalid or has expired. Please sign in or request a new email.'**
  String get authCallbackInvalidLink;

  /// No description provided for @errAuthInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'The 6-digit code is invalid or has expired. Check your email or request a new one.'**
  String get errAuthInvalidOtp;

  /// No description provided for @errAuthSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again to keep syncing your receipts.'**
  String get errAuthSessionExpired;

  /// No description provided for @authForgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get authForgotPasswordLink;

  /// No description provided for @authForgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get authForgotPasswordTitle;

  /// No description provided for @authForgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we\'ll send you a link and a 6-digit code to create a new password.'**
  String get authForgotPasswordSubtitle;

  /// No description provided for @authForgotPasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Send link & code'**
  String get authForgotPasswordButton;

  /// No description provided for @authForgotPasswordBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get authForgotPasswordBackToSignIn;

  /// No description provided for @authVerifyOtpSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Opened the email on a PC or another device? Enter the 6-digit code:'**
  String get authVerifyOtpSectionLabel;

  /// No description provided for @authVerifyOtpButton.
  ///
  /// In en, this message translates to:
  /// **'Verify code'**
  String get authVerifyOtpButton;

  /// No description provided for @authRecoveryEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get authRecoveryEmailTitle;

  /// No description provided for @authRecoveryEmailBody.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for {email}, we sent a link and a 6-digit code. Tap the link on this phone or enter the code below.'**
  String authRecoveryEmailBody(String email);

  /// No description provided for @authResetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Create new password'**
  String get authResetPasswordTitle;

  /// No description provided for @authResetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a new secure password for your Kesta account.'**
  String get authResetPasswordSubtitle;

  /// No description provided for @authResetPasswordNewLabel.
  ///
  /// In en, this message translates to:
  /// **'New password (min. 6 characters)'**
  String get authResetPasswordNewLabel;

  /// No description provided for @authResetPasswordConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get authResetPasswordConfirmLabel;

  /// No description provided for @authResetPasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Save & Sign In'**
  String get authResetPasswordButton;

  /// No description provided for @errNetworkOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get errNetworkOffline;

  /// No description provided for @errAuthOffline.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in or create an account because there is no internet connection. Please connect and try again.'**
  String get errAuthOffline;

  /// No description provided for @errAuthGoogleCancelled.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in was cancelled.'**
  String get errAuthGoogleCancelled;

  /// No description provided for @errAuthGoogleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not complete Google sign-in. Please try again later.'**
  String get errAuthGoogleUnavailable;

  /// No description provided for @errAuthInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get errAuthInvalidEmail;

  /// No description provided for @errAuthConfirmEmail.
  ///
  /// In en, this message translates to:
  /// **'Account created. Check your email to confirm it before signing in.'**
  String get errAuthConfirmEmail;

  /// No description provided for @errAuthEmailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered in Kesta. Please sign in instead.'**
  String get errAuthEmailAlreadyRegistered;

  /// No description provided for @errAuthRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts in a short time. Please wait a few seconds and try again.'**
  String get errAuthRateLimited;

  /// No description provided for @errAuthGeneric.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in right now. Please try again.'**
  String get errAuthGeneric;

  /// No description provided for @errServerTimeout.
  ///
  /// In en, this message translates to:
  /// **'The connection timed out. Please try again.'**
  String get errServerTimeout;

  /// No description provided for @errServerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The service is temporarily unavailable. Please try again in a moment.'**
  String get errServerUnavailable;

  /// No description provided for @errScanImageUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Could not read the receipt clearly enough. Move closer to the items and try again.'**
  String get errScanImageUnreadable;

  /// No description provided for @errAccountDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete your account on the server. Check your connection and try again.'**
  String get errAccountDeleteFailed;

  /// No description provided for @errMerchantRequired.
  ///
  /// In en, this message translates to:
  /// **'Merchant name is required.'**
  String get errMerchantRequired;

  /// No description provided for @errItemsRequired.
  ///
  /// In en, this message translates to:
  /// **'The receipt must include at least one item.'**
  String get errItemsRequired;

  /// No description provided for @errBudgetLimitInvalid.
  ///
  /// In en, this message translates to:
  /// **'The monthly limit must be greater than 0.'**
  String get errBudgetLimitInvalid;

  /// No description provided for @errReceiptNotFound.
  ///
  /// In en, this message translates to:
  /// **'The requested receipt could not be found.'**
  String get errReceiptNotFound;

  /// No description provided for @errReceiptDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This receipt has already been registered.'**
  String get errReceiptDuplicate;

  /// No description provided for @errUnknown.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Please try again.'**
  String get errUnknown;

  /// No description provided for @homeWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back,'**
  String get homeWelcomeBack;

  /// No description provided for @homeTotalSpentLabel.
  ///
  /// In en, this message translates to:
  /// **'Total spent in receipts'**
  String get homeTotalSpentLabel;

  /// No description provided for @homeReceiptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 receipt} other{{count} receipts}}'**
  String homeReceiptCount(int count);

  /// No description provided for @homeProductCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String homeProductCount(int count);

  /// No description provided for @homeSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search receipts'**
  String get homeSearchTooltip;

  /// No description provided for @homeSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettingsTooltip;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your basket is empty'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan your first receipt with the center button to extract your items with AI.'**
  String get homeEmptySubtitle;

  /// No description provided for @homeCategoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No receipts in this category'**
  String get homeCategoryEmptyTitle;

  /// No description provided for @homeViewAllReceipts.
  ///
  /// In en, this message translates to:
  /// **'View all receipts'**
  String get homeViewAllReceipts;

  /// No description provided for @homeDeleteTicketTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete receipt'**
  String get homeDeleteTicketTitle;

  /// No description provided for @homeDeleteTicketConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the receipt from {merchant}?'**
  String homeDeleteTicketConfirm(String merchant);

  /// No description provided for @homeViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View receipt details'**
  String get homeViewDetails;

  /// No description provided for @homeDeleteTicketAction.
  ///
  /// In en, this message translates to:
  /// **'Delete receipt'**
  String get homeDeleteTicketAction;

  /// No description provided for @homeRecentReceipts.
  ///
  /// In en, this message translates to:
  /// **'Recent receipts'**
  String get homeRecentReceipts;

  /// No description provided for @addModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Receipt'**
  String get addModalTitle;

  /// No description provided for @addModalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to register your purchase'**
  String get addModalSubtitle;

  /// No description provided for @addModalScanCamera.
  ///
  /// In en, this message translates to:
  /// **'Scan with camera'**
  String get addModalScanCamera;

  /// No description provided for @addModalScanCameraDesc.
  ///
  /// In en, this message translates to:
  /// **'Auto-crop & AI extraction in seconds'**
  String get addModalScanCameraDesc;

  /// No description provided for @addModalPickGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get addModalPickGallery;

  /// No description provided for @addModalPickGalleryDesc.
  ///
  /// In en, this message translates to:
  /// **'Import a saved photo of your receipt'**
  String get addModalPickGalleryDesc;

  /// No description provided for @addModalImportFile.
  ///
  /// In en, this message translates to:
  /// **'Import PDF or image'**
  String get addModalImportFile;

  /// No description provided for @addModalImportFileDesc.
  ///
  /// In en, this message translates to:
  /// **'Digital invoices and e-receipts'**
  String get addModalImportFileDesc;

  /// No description provided for @addModalManualEntry.
  ///
  /// In en, this message translates to:
  /// **'Manual entry'**
  String get addModalManualEntry;

  /// No description provided for @addModalManualEntryDesc.
  ///
  /// In en, this message translates to:
  /// **'Create a blank receipt and add items'**
  String get addModalManualEntryDesc;

  /// No description provided for @aiScanningTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading receipt with AI'**
  String get aiScanningTitle;

  /// No description provided for @aiScanningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Analyzing image and detecting items...'**
  String get aiScanningSubtitle;

  /// No description provided for @aiScanningPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Extracting receipt from PDF'**
  String get aiScanningPdfTitle;

  /// No description provided for @aiScanningPdfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Processing PDF document and extracting lines...'**
  String get aiScanningPdfSubtitle;

  /// No description provided for @aiScanningTip.
  ///
  /// In en, this message translates to:
  /// **'This usually takes a few seconds'**
  String get aiScanningTip;

  /// No description provided for @aiScanErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not read the receipt'**
  String get aiScanErrorTitle;

  /// No description provided for @aiScanErrorDefault.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t extract the items clearly. Try getting closer to the receipt in good lighting.'**
  String get aiScanErrorDefault;

  /// No description provided for @aiScanTip1.
  ///
  /// In en, this message translates to:
  /// **'Lay the receipt flat on a dark surface'**
  String get aiScanTip1;

  /// No description provided for @aiScanTip2.
  ///
  /// In en, this message translates to:
  /// **'Make sure all prices and text are in focus'**
  String get aiScanTip2;

  /// No description provided for @aiScanTip3.
  ///
  /// In en, this message translates to:
  /// **'Avoid shadows or glare on thermal paper'**
  String get aiScanTip3;

  /// No description provided for @aiScanRetryCamera.
  ///
  /// In en, this message translates to:
  /// **'Retry with camera'**
  String get aiScanRetryCamera;

  /// No description provided for @aiScanRetryGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose another photo'**
  String get aiScanRetryGallery;

  /// No description provided for @aiScanManualFallback.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get aiScanManualFallback;

  /// No description provided for @scannerCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close scanner'**
  String get scannerCloseTooltip;

  /// No description provided for @scannerFlashTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle flash'**
  String get scannerFlashTooltip;

  /// No description provided for @scannerPlaceDocumentHint.
  ///
  /// In en, this message translates to:
  /// **'Place the receipt inside the frame'**
  String get scannerPlaceDocumentHint;

  /// No description provided for @scannerAutoLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get scannerAutoLabel;

  /// No description provided for @scannerManualLabel.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get scannerManualLabel;

  /// No description provided for @scannerGalleryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open gallery'**
  String get scannerGalleryTooltip;

  /// No description provided for @scannerCaptureTooltip.
  ///
  /// In en, this message translates to:
  /// **'Capture receipt'**
  String get scannerCaptureTooltip;

  /// No description provided for @scannerManualEntryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Manual entry'**
  String get scannerManualEntryTooltip;

  /// No description provided for @scannerProcessError.
  ///
  /// In en, this message translates to:
  /// **'Could not process the scanned image.'**
  String get scannerProcessError;

  /// No description provided for @scannerCameraError.
  ///
  /// In en, this message translates to:
  /// **'Could not access the camera.'**
  String get scannerCameraError;

  /// No description provided for @scannerGalleryError.
  ///
  /// In en, this message translates to:
  /// **'Could not open image from gallery.'**
  String get scannerGalleryError;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Receipt'**
  String get reviewTitle;

  /// No description provided for @reviewConfirmTooltip.
  ///
  /// In en, this message translates to:
  /// **'Confirm and save to Kesta'**
  String get reviewConfirmTooltip;

  /// No description provided for @reviewNoDraft.
  ///
  /// In en, this message translates to:
  /// **'No active draft.'**
  String get reviewNoDraft;

  /// No description provided for @reviewMerchantLabel.
  ///
  /// In en, this message translates to:
  /// **'Store / Merchant'**
  String get reviewMerchantLabel;

  /// No description provided for @reviewDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date (MM/DD/YYYY)'**
  String get reviewDateLabel;

  /// No description provided for @reviewPickDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get reviewPickDateTooltip;

  /// No description provided for @reviewCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get reviewCategoryLabel;

  /// No description provided for @reviewCategorySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Select category'**
  String get reviewCategorySheetTitle;

  /// No description provided for @reviewDeductibleTitle.
  ///
  /// In en, this message translates to:
  /// **'Tax-deductible expense (VAT / Income Tax)'**
  String get reviewDeductibleTitle;

  /// No description provided for @reviewDeductibleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Include when exporting deductible receipts to CSV'**
  String get reviewDeductibleSubtitle;

  /// No description provided for @reviewTicketTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Receipt total'**
  String get reviewTicketTotalLabel;

  /// No description provided for @reviewProductsHeader.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get reviewProductsHeader;

  /// No description provided for @reviewItemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get reviewItemNameLabel;

  /// No description provided for @reviewItemQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get reviewItemQtyLabel;

  /// No description provided for @reviewItemUnitPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get reviewItemUnitPriceLabel;

  /// No description provided for @reviewItemWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get reviewItemWeightLabel;

  /// No description provided for @reviewItemPricePerKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Price per kg'**
  String get reviewItemPricePerKgLabel;

  /// No description provided for @reviewItemTotalPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Total price'**
  String get reviewItemTotalPriceLabel;

  /// No description provided for @reviewRecalculate.
  ///
  /// In en, this message translates to:
  /// **'Recalculate'**
  String get reviewRecalculate;

  /// No description provided for @reviewDeleteItemTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove item #{index}'**
  String reviewDeleteItemTooltip(int index);

  /// No description provided for @reviewErrMerchantEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter the store name.'**
  String get reviewErrMerchantEmpty;

  /// No description provided for @reviewErrDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid date (MM/DD/YYYY).'**
  String get reviewErrDateInvalid;

  /// No description provided for @reviewErrNoItems.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item to the receipt.'**
  String get reviewErrNoItems;

  /// No description provided for @reviewErrSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the receipt.'**
  String get reviewErrSaveFailed;

  /// No description provided for @detailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt Details'**
  String get detailsTitle;

  /// No description provided for @detailsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Receipt not found.'**
  String get detailsNotFound;

  /// No description provided for @detailsEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit receipt lines'**
  String get detailsEditTooltip;

  /// No description provided for @detailsDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete receipt'**
  String get detailsDeleteTooltip;

  /// No description provided for @detailsDeductibleBadge.
  ///
  /// In en, this message translates to:
  /// **'Tax-deductible expense (VAT / Income Tax)'**
  String get detailsDeductibleBadge;

  /// No description provided for @detailsPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Scanned physical receipt'**
  String get detailsPhotoTitle;

  /// No description provided for @detailsPhotoTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to zoom'**
  String get detailsPhotoTapHint;

  /// No description provided for @detailsProductsHeader.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get detailsProductsHeader;

  /// No description provided for @detailsProductsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any item to compare its price across stores'**
  String get detailsProductsHint;

  /// No description provided for @detailsQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity: {qty}'**
  String detailsQuantityLabel(String qty);

  /// No description provided for @detailsVatHeader.
  ///
  /// In en, this message translates to:
  /// **'VAT Breakdown'**
  String get detailsVatHeader;

  /// No description provided for @detailsVatRate.
  ///
  /// In en, this message translates to:
  /// **'VAT {rate}%'**
  String detailsVatRate(int rate);

  /// No description provided for @detailsVatLine.
  ///
  /// In en, this message translates to:
  /// **'Tax: {vat} (Base: {net})'**
  String detailsVatLine(String vat, String net);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search store or product...'**
  String get searchHint;

  /// No description provided for @searchFilterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter by category'**
  String get searchFilterTooltip;

  /// No description provided for @searchFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by category'**
  String get searchFilterTitle;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching receipts'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try another store, product, or clear the active filter.'**
  String get searchEmptySubtitle;

  /// No description provided for @searchClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get searchClearFilter;

  /// No description provided for @analyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analyticsTitle;

  /// No description provided for @analyticsBudgetsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Configure budgets'**
  String get analyticsBudgetsTooltip;

  /// No description provided for @analyticsPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get analyticsPeriodMonth;

  /// No description provided for @analyticsPeriodYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get analyticsPeriodYear;

  /// No description provided for @analyticsPeriodAll.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get analyticsPeriodAll;

  /// No description provided for @analyticsFullHistory.
  ///
  /// In en, this message translates to:
  /// **'Full History'**
  String get analyticsFullHistory;

  /// No description provided for @analyticsYearLabel.
  ///
  /// In en, this message translates to:
  /// **'Year {year}'**
  String analyticsYearLabel(int year);

  /// No description provided for @analyticsSelectMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Select month'**
  String get analyticsSelectMonthTitle;

  /// No description provided for @analyticsKpiTickets.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get analyticsKpiTickets;

  /// No description provided for @analyticsKpiTotal.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get analyticsKpiTotal;

  /// No description provided for @analyticsKpiAvg.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get analyticsKpiAvg;

  /// No description provided for @analyticsStoresHeader.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get analyticsStoresHeader;

  /// No description provided for @analyticsMostVisited.
  ///
  /// In en, this message translates to:
  /// **'Most visited store'**
  String get analyticsMostVisited;

  /// No description provided for @analyticsMostExpensive.
  ///
  /// In en, this message translates to:
  /// **'Most expensive store'**
  String get analyticsMostExpensive;

  /// No description provided for @analyticsVisitsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 visit} other{{count} visits}}'**
  String analyticsVisitsCount(int count);

  /// No description provided for @analyticsByMonthHeader.
  ///
  /// In en, this message translates to:
  /// **'Monthly spending'**
  String get analyticsByMonthHeader;

  /// No description provided for @analyticsByCategoryHeader.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get analyticsByCategoryHeader;

  /// No description provided for @analyticsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No data for this period'**
  String get analyticsEmptyTitle;

  /// No description provided for @analyticsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan or add a receipt to see your spending breakdown.'**
  String get analyticsEmptySubtitle;

  /// No description provided for @analyticsBudgetsCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Budgets & Alerts'**
  String get analyticsBudgetsCardTitle;

  /// No description provided for @analyticsBudgetsCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set spending limits per category'**
  String get analyticsBudgetsCardSubtitle;

  /// No description provided for @priceHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Price Comparator'**
  String get priceHistoryTitle;

  /// No description provided for @priceHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No price history available for this product.'**
  String get priceHistoryEmpty;

  /// No description provided for @priceHistoryMin.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get priceHistoryMin;

  /// No description provided for @priceHistoryLast.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get priceHistoryLast;

  /// No description provided for @priceHistoryMax.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get priceHistoryMax;

  /// No description provided for @priceHistoryAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Price drop alert'**
  String get priceHistoryAlertTitle;

  /// No description provided for @priceHistoryAlertSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notify when it costs less at any store'**
  String get priceHistoryAlertSubtitle;

  /// No description provided for @priceHistoryByStoreHeader.
  ///
  /// In en, this message translates to:
  /// **'Store price log'**
  String get priceHistoryByStoreHeader;

  /// No description provided for @priceHistoryNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No purchase records yet.'**
  String get priceHistoryNoRecords;

  /// No description provided for @budgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets & Alerts'**
  String get budgetsTitle;

  /// No description provided for @budgetsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No budgets configured'**
  String get budgetsEmptyTitle;

  /// No description provided for @budgetsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your monthly spending limits will appear here.'**
  String get budgetsEmptySubtitle;

  /// No description provided for @budgetsGlobalLabel.
  ///
  /// In en, this message translates to:
  /// **'Global Monthly Budget'**
  String get budgetsGlobalLabel;

  /// No description provided for @budgetsEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit limit for {category}'**
  String budgetsEditTooltip(String category);

  /// No description provided for @budgetsEditDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Limit for {category}'**
  String budgetsEditDialogTitle(String category);

  /// No description provided for @budgetsLimitInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit ({currency})'**
  String budgetsLimitInputLabel(String currency);

  /// No description provided for @budgetsLimitInvalidError.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than 0.'**
  String get budgetsLimitInvalidError;

  /// No description provided for @budgetsSpentOfLimit.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit}'**
  String budgetsSpentOfLimit(String spent, String limit);

  /// No description provided for @budgetsOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get budgetsOverBudget;

  /// No description provided for @budgetsNearLimit.
  ///
  /// In en, this message translates to:
  /// **'Near limit'**
  String get budgetsNearLimit;

  /// No description provided for @budgetsOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get budgetsOnTrack;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings & Export'**
  String get settingsTitle;

  /// No description provided for @settingsFreemiumBadge.
  ///
  /// In en, this message translates to:
  /// **'Freemium'**
  String get settingsFreemiumBadge;

  /// No description provided for @settingsAiScannerTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Smart Scanner'**
  String get settingsAiScannerTitle;

  /// No description provided for @settingsAiScannerDesc.
  ///
  /// In en, this message translates to:
  /// **'Kesta extracts and catalogs your receipts with computer vision: store, date, item breakdown & VAT details.'**
  String get settingsAiScannerDesc;

  /// No description provided for @settingsUnlimitedScannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart scanning with AI'**
  String get settingsUnlimitedScannerTitle;

  /// No description provided for @settingsUnlimitedScannerDesc.
  ///
  /// In en, this message translates to:
  /// **'Receipt extraction powered by computer vision & generative AI'**
  String get settingsUnlimitedScannerDesc;

  /// No description provided for @settingsPreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferencesTitle;

  /// No description provided for @settingsThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeLabel;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get settingsThemeSystem;

  /// No description provided for @settingsLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageLabel;

  /// No description provided for @settingsCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Main Currency'**
  String get settingsCurrencyLabel;

  /// No description provided for @settingsAccountingExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounting Export (Freelance)'**
  String get settingsAccountingExportTitle;

  /// No description provided for @settingsAccountingExportDesc.
  ///
  /// In en, this message translates to:
  /// **'Generates a CSV file with taxable base, VAT breakdown, and totals.'**
  String get settingsAccountingExportDesc;

  /// No description provided for @settingsDeductibleOnlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Only tax-deductible receipts'**
  String get settingsDeductibleOnlyLabel;

  /// No description provided for @settingsDownloadCsvButton.
  ///
  /// In en, this message translates to:
  /// **'Download CSV book with VAT'**
  String get settingsDownloadCsvButton;

  /// No description provided for @settingsCsvReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'CSV Export Ready'**
  String get settingsCsvReadyTitle;

  /// No description provided for @settingsCsvExportError.
  ///
  /// In en, this message translates to:
  /// **'Could not generate the CSV export.'**
  String get settingsCsvExportError;

  /// No description provided for @settingsHelpAndLegalTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Legal'**
  String get settingsHelpAndLegalTitle;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'How your data & receipts are processed'**
  String get settingsPrivacySubtitle;

  /// No description provided for @settingsEulaTitle.
  ///
  /// In en, this message translates to:
  /// **'EULA'**
  String get settingsEulaTitle;

  /// No description provided for @settingsEulaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'End-User License Agreement'**
  String get settingsEulaSubtitle;

  /// No description provided for @settingsContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get settingsContactTitle;

  /// No description provided for @settingsContactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Questions, feedback, or support'**
  String get settingsContactSubtitle;

  /// No description provided for @settingsTutorialTitle.
  ///
  /// In en, this message translates to:
  /// **'View Tutorial'**
  String get settingsTutorialTitle;

  /// No description provided for @settingsTutorialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Step-by-step walkthrough of features'**
  String get settingsTutorialSubtitle;

  /// No description provided for @settingsRateAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate the App'**
  String get settingsRateAppTitle;

  /// No description provided for @settingsRateDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Enjoying Kesta?'**
  String get settingsRateDialogTitle;

  /// No description provided for @settingsRateDialogDesc.
  ///
  /// In en, this message translates to:
  /// **'Your rating helps us keep improving the AI scanner and adding new features.'**
  String get settingsRateDialogDesc;

  /// No description provided for @settingsRateThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating Kesta!'**
  String get settingsRateThanks;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get settingsSignOut;

  /// No description provided for @settingsSignOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutConfirmTitle;

  /// No description provided for @settingsSignOutConfirmDesc.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to access your synced receipts.'**
  String get settingsSignOutConfirmDesc;

  /// No description provided for @settingsDeleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account and data'**
  String get settingsDeleteAccountTitle;

  /// No description provided for @settingsDeleteAccountDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete account'**
  String get settingsDeleteAccountDialogTitle;

  /// No description provided for @settingsDeleteAccountDialogDesc.
  ///
  /// In en, this message translates to:
  /// **'We will immediately delete your account and all receipts both in the cloud and on this device. No trace remains.'**
  String get settingsDeleteAccountDialogDesc;

  /// No description provided for @settingsDeleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDeleteAccountConfirm;

  /// No description provided for @contactModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactModalTitle;

  /// No description provided for @contactModalDesc.
  ///
  /// In en, this message translates to:
  /// **'Have questions, suggestions, or found an issue? We are here to help.'**
  String get contactModalDesc;

  /// No description provided for @contactOpenMailApp.
  ///
  /// In en, this message translates to:
  /// **'Open mail app'**
  String get contactOpenMailApp;

  /// No description provided for @contactMailCopiedFallback.
  ///
  /// In en, this message translates to:
  /// **'Could not open the mail app. Support email copied to clipboard.'**
  String get contactMailCopiedFallback;

  /// No description provided for @tutorialStep1Tag.
  ///
  /// In en, this message translates to:
  /// **'STEP 1 OF 4'**
  String get tutorialStep1Tag;

  /// No description provided for @tutorialStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Scan any receipt in seconds'**
  String get tutorialStep1Title;

  /// No description provided for @tutorialStep1Desc.
  ///
  /// In en, this message translates to:
  /// **'Point your camera or upload a photo/PDF. Kesta AI automatically reads the store, date, every item, weights and VAT.'**
  String get tutorialStep1Desc;

  /// No description provided for @tutorialStep2Tag.
  ///
  /// In en, this message translates to:
  /// **'STEP 2 OF 4'**
  String get tutorialStep2Tag;

  /// No description provided for @tutorialStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Compare prices across stores'**
  String get tutorialStep2Title;

  /// No description provided for @tutorialStep2Desc.
  ///
  /// In en, this message translates to:
  /// **'Tap any product inside a saved receipt to see its historical price evolution and find where it is cheapest.'**
  String get tutorialStep2Desc;

  /// No description provided for @tutorialStep3Tag.
  ///
  /// In en, this message translates to:
  /// **'STEP 3 OF 4'**
  String get tutorialStep3Tag;

  /// No description provided for @tutorialStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Budgets, Analytics & VAT CSV'**
  String get tutorialStep3Title;

  /// No description provided for @tutorialStep3Desc.
  ///
  /// In en, this message translates to:
  /// **'Track monthly spending by category, set budget alerts, mark deductible expenses and export CSV books for accounting.'**
  String get tutorialStep3Desc;

  /// No description provided for @tutorialStep4Tag.
  ///
  /// In en, this message translates to:
  /// **'YOUR FIRST STEP'**
  String get tutorialStep4Tag;

  /// No description provided for @tutorialStep4Title.
  ///
  /// In en, this message translates to:
  /// **'Ready to take control?'**
  String get tutorialStep4Title;

  /// No description provided for @tutorialStep4Desc.
  ///
  /// In en, this message translates to:
  /// **'Scan your first receipt now or add one manually to start building your smart price history.'**
  String get tutorialStep4Desc;

  /// No description provided for @tutorialStartScanning.
  ///
  /// In en, this message translates to:
  /// **'Scan my first receipt'**
  String get tutorialStartScanning;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get onboardingGotIt;

  /// No description provided for @onboardingPlayDemo.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get onboardingPlayDemo;

  /// No description provided for @onboardingPauseDemo.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get onboardingPauseDemo;

  /// No description provided for @onboardingSlide1Title.
  ///
  /// In en, this message translates to:
  /// **'Scan any receipt in 1 tap'**
  String get onboardingSlide1Title;

  /// No description provided for @onboardingSlide1Desc.
  ///
  /// In en, this message translates to:
  /// **'Tap the center button, point at your receipt and AI extracts store, items, weights and VAT.'**
  String get onboardingSlide1Desc;

  /// No description provided for @onboardingSlide1Scene1.
  ///
  /// In en, this message translates to:
  /// **'1 · Tap scan button'**
  String get onboardingSlide1Scene1;

  /// No description provided for @onboardingSlide1Scene2.
  ///
  /// In en, this message translates to:
  /// **'2 · AI reading receipt'**
  String get onboardingSlide1Scene2;

  /// No description provided for @onboardingSlide1Scene3.
  ///
  /// In en, this message translates to:
  /// **'3 · Saved in Kesta!'**
  String get onboardingSlide1Scene3;

  /// No description provided for @onboardingSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'Filter spending in a tap'**
  String get onboardingSlide2Title;

  /// No description provided for @onboardingSlide2Desc.
  ///
  /// In en, this message translates to:
  /// **'Every receipt gets its category and icon. Tap Fuel, Supermarket or Services to filter instantly.'**
  String get onboardingSlide2Desc;

  /// No description provided for @onboardingSlide2Scene1.
  ///
  /// In en, this message translates to:
  /// **'1 · Tap Fuel'**
  String get onboardingSlide2Scene1;

  /// No description provided for @onboardingSlide2Scene2.
  ///
  /// In en, this message translates to:
  /// **'2 · Tap Supermarket'**
  String get onboardingSlide2Scene2;

  /// No description provided for @onboardingSlide2Scene3.
  ///
  /// In en, this message translates to:
  /// **'3 · Tap Services'**
  String get onboardingSlide2Scene3;

  /// No description provided for @onboardingSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Find the lowest price'**
  String get onboardingSlide3Title;

  /// No description provided for @onboardingSlide3Desc.
  ///
  /// In en, this message translates to:
  /// **'Tap any item inside a receipt to compare its price per kg across stores and save.'**
  String get onboardingSlide3Desc;

  /// No description provided for @onboardingSlide3Scene1.
  ///
  /// In en, this message translates to:
  /// **'1 · Tap \"BANANA\"'**
  String get onboardingSlide3Scene1;

  /// No description provided for @onboardingSlide3Scene2.
  ///
  /// In en, this message translates to:
  /// **'2 · Comparing stores'**
  String get onboardingSlide3Scene2;

  /// No description provided for @onboardingSlide3Scene3.
  ///
  /// In en, this message translates to:
  /// **'3 · 11% cheaper at DIA'**
  String get onboardingSlide3Scene3;

  /// No description provided for @onboardingSlide4Title.
  ///
  /// In en, this message translates to:
  /// **'Budgets & VAT CSV export'**
  String get onboardingSlide4Title;

  /// No description provided for @onboardingSlide4Desc.
  ///
  /// In en, this message translates to:
  /// **'Mark expenses as tax-deductible, track monthly limits and export clean CSV books.'**
  String get onboardingSlide4Desc;

  /// No description provided for @onboardingSlide4Scene1.
  ///
  /// In en, this message translates to:
  /// **'1 · Mark deductible'**
  String get onboardingSlide4Scene1;

  /// No description provided for @onboardingSlide4Scene2.
  ///
  /// In en, this message translates to:
  /// **'2 · Budget updated'**
  String get onboardingSlide4Scene2;

  /// No description provided for @onboardingSlide4Scene3.
  ///
  /// In en, this message translates to:
  /// **'3 · VAT CSV ready'**
  String get onboardingSlide4Scene3;

  /// No description provided for @recurringTitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring Expenses'**
  String get recurringTitle;

  /// No description provided for @recurringTooltip.
  ///
  /// In en, this message translates to:
  /// **'Recurring expenses'**
  String get recurringTooltip;

  /// No description provided for @recurringAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add recurring expense'**
  String get recurringAddTooltip;

  /// No description provided for @recurringAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add recurring expense'**
  String get recurringAddAction;

  /// No description provided for @recurringMonthlyTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Fixed monthly total'**
  String get recurringMonthlyTotalLabel;

  /// No description provided for @recurringActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No active expenses} =1{1 active expense} other{{count} active expenses}}'**
  String recurringActiveCount(int count);

  /// No description provided for @recurringEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recurring expenses'**
  String get recurringEmptyTitle;

  /// No description provided for @recurringEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your subscriptions, rent, or fixed bills to record them automatically every month.'**
  String get recurringEmptySubtitle;

  /// No description provided for @recurringDayOfMonthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Recorded on day {day} of each month'**
  String recurringDayOfMonthSubtitle(int day);

  /// No description provided for @recurringPausedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Paused · Day {day} of each month'**
  String recurringPausedSubtitle(int day);

  /// No description provided for @recurringEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String recurringEditTooltip(String name);

  /// No description provided for @recurringToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle {name} active state'**
  String recurringToggleTooltip(String name);

  /// No description provided for @recurringCreateDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'New recurring expense'**
  String get recurringCreateDialogTitle;

  /// No description provided for @recurringEditDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit recurring expense'**
  String get recurringEditDialogTitle;

  /// No description provided for @recurringNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense name'**
  String get recurringNameLabel;

  /// No description provided for @recurringNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Rent, Gym, Internet...'**
  String get recurringNameHint;

  /// No description provided for @recurringAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly amount ({currency})'**
  String recurringAmountLabel(String currency);

  /// No description provided for @recurringDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Billing day (1-31)'**
  String get recurringDayLabel;

  /// No description provided for @recurringDeductibleLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax-deductible'**
  String get recurringDeductibleLabel;

  /// No description provided for @recurringDeductibleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Include when exporting deductible receipts'**
  String get recurringDeductibleSubtitle;

  /// No description provided for @recurringEditNote.
  ///
  /// In en, this message translates to:
  /// **'Changes will apply starting this month without altering past months.'**
  String get recurringEditNote;

  /// No description provided for @recurringErrNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name for the expense.'**
  String get recurringErrNameEmpty;

  /// No description provided for @recurringErrAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than 0.'**
  String get recurringErrAmountInvalid;

  /// No description provided for @recurringErrDayInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid day between 1 and 31.'**
  String get recurringErrDayInvalid;

  /// No description provided for @recurringSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the recurring expense.'**
  String get recurringSaveError;

  /// No description provided for @recurringBadgeShort.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get recurringBadgeShort;

  /// No description provided for @reviewRecurringTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly recurring expense'**
  String get reviewRecurringTitle;

  /// No description provided for @reviewRecurringSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Will be recorded automatically on day {day} of each month'**
  String reviewRecurringSubtitle(int day);

  /// No description provided for @recurringDetailsBadge.
  ///
  /// In en, this message translates to:
  /// **'Monthly recurring · Day {day}'**
  String recurringDetailsBadge(int day);

  /// No description provided for @recurringManageAction.
  ///
  /// In en, this message translates to:
  /// **'Manage recurring'**
  String get recurringManageAction;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'New update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateVersionTransition.
  ///
  /// In en, this message translates to:
  /// **'v{current} → v{latest}'**
  String updateVersionTransition(String current, String latest);

  /// No description provided for @updateReleaseNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateReleaseNotesLabel;

  /// No description provided for @updateDefaultNotes.
  ///
  /// In en, this message translates to:
  /// **'Performance improvements, stability fixes, and new features.'**
  String get updateDefaultNotes;

  /// No description provided for @updateActionNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateActionNow;

  /// No description provided for @updateActionLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateActionLater;

  /// No description provided for @updateActionOpenGithub.
  ///
  /// In en, this message translates to:
  /// **'Open on GitHub'**
  String get updateActionOpenGithub;

  /// No description provided for @updateActionInstallAgain.
  ///
  /// In en, this message translates to:
  /// **'Install APK'**
  String get updateActionInstallAgain;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading update...'**
  String get updateDownloading;

  /// No description provided for @updatePermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enable \'Allow from this source\' in Settings and tap \'Install APK\' to finish updating.'**
  String get updatePermissionNeeded;

  /// No description provided for @updateDownloadError.
  ///
  /// In en, this message translates to:
  /// **'Could not download the update. You can open GitHub to download it manually.'**
  String get updateDownloadError;

  /// No description provided for @settingsCheckUpdatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsCheckUpdatesTitle;

  /// No description provided for @settingsCheckUpdatesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check if a newer version is available on GitHub'**
  String get settingsCheckUpdatesSubtitle;

  /// No description provided for @settingsUpToDateSnackbar.
  ///
  /// In en, this message translates to:
  /// **'You already have the latest version of Kesta.'**
  String get settingsUpToDateSnackbar;

  /// No description provided for @settingsUpdateCheckError.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates. Check your connection.'**
  String get settingsUpdateCheckError;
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
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
