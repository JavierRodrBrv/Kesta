import '../../l10n/app_localizations.dart';
import '../error/error_mapper.dart';
import '../error/failures.dart';

/// Resolves a [Failure] into a friendly, locale-aware message using [l10n].
String localizedFailureMessage(
  Failure? failure,
  AppLocalizations l10n, {
  String? fallback,
  bool isAuth = false,
}) {
  if (failure != null) {
    final AppErrorCode? code = failure.code;
    if (code != null) {
      return switch (code) {
        AppErrorCode.networkOffline => l10n.errNetworkOffline,
        AppErrorCode.authOffline => l10n.errAuthOffline,
        AppErrorCode.authGoogleCancelled => l10n.errAuthGoogleCancelled,
        AppErrorCode.authGoogleUnavailable => l10n.errAuthGoogleUnavailable,
        AppErrorCode.authInvalidEmail => l10n.errAuthInvalidEmail,
        AppErrorCode.authPasswordTooShort => l10n.authPasswordTooShort,
        AppErrorCode.authConfirmEmail => l10n.errAuthConfirmEmail,
        AppErrorCode.authInvalidCredentials => l10n.authInvalidCredentials,
        AppErrorCode.authInvalidOtp => l10n.errAuthInvalidOtp,
        AppErrorCode.authSessionExpired => l10n.errAuthSessionExpired,
        AppErrorCode.authEmailAlreadyRegistered =>
          l10n.errAuthEmailAlreadyRegistered,
        AppErrorCode.authRateLimited => l10n.errAuthRateLimited,
        AppErrorCode.authGenericFailed => l10n.errAuthGeneric,
        AppErrorCode.scanOffline => l10n.offlineScanError,
        AppErrorCode.scanImageUnreadable => l10n.errScanImageUnreadable,
        AppErrorCode.serverTimeout => l10n.errServerTimeout,
        AppErrorCode.serverUnavailable => l10n.errServerUnavailable,
        AppErrorCode.accountDeleteFailed => l10n.errAccountDeleteFailed,
        AppErrorCode.merchantRequired => l10n.errMerchantRequired,
        AppErrorCode.itemsRequired => l10n.errItemsRequired,
        AppErrorCode.budgetLimitInvalid => l10n.errBudgetLimitInvalid,
        AppErrorCode.receiptNotFound => l10n.errReceiptNotFound,
        AppErrorCode.receiptDuplicate => l10n.errReceiptDuplicate,
        AppErrorCode.unknown => l10n.errUnknown,
      };
    }
    if (failure is NetworkFailure) {
      return isAuth ? l10n.errAuthOffline : l10n.errNetworkOffline;
    }
  }

  final String? candidate = fallback ?? failure?.message;
  if (candidate != null && candidate.trim().isNotEmpty) {
    return localizedRawError(candidate, l10n, isAuth: isAuth);
  }
  return isAuth ? l10n.errAuthGeneric : l10n.errUnknown;
}

/// Maps any caught [Object] directly to its localized user-facing message.
String localizedExceptionMessage(
  Object error,
  AppLocalizations l10n, {
  bool isAuth = false,
}) {
  final Failure failure = mapExceptionToFailure(error, isAuth: isAuth);
  return localizedFailureMessage(failure, l10n, isAuth: isAuth);
}

/// Safety-net normalizer for legacy raw string errors so technical socket/HTTP
/// messages never reach the user even if emitted without an [AppErrorCode].
String localizedRawError(
  String raw,
  AppLocalizations l10n, {
  bool isAuth = false,
}) {
  final String lower = raw.toLowerCase();
  if (lower.contains('socketexception') ||
      lower.contains('clientexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('network is unreachable') ||
      lower.contains('error de conexión') ||
      lower.contains('conexión a internet')) {
    return isAuth ? l10n.errAuthOffline : l10n.errNetworkOffline;
  }
  if (lower.contains('timeout') || lower.contains('timed out')) {
    return l10n.errServerTimeout;
  }
  return raw;
}
