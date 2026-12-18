import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../entities/ticket_entities.dart';

abstract interface class TicketRepository {
  Future<Either<Failure, UserProfile>> signIn({
    required String email,
    required String provider,
    String? password,
    bool isSignUp = false,
    String? fullName,
    String? nonce,
  });

  Future<Either<Failure, UserProfile>> completeAuthCallback({
    required String accessToken,
    String? refreshToken,
  });

  Future<Either<Failure, void>> resendConfirmationEmail(String email);

  Future<Either<Failure, void>> requestPasswordReset(String email);

  Future<Either<Failure, UserProfile>> verifyEmailOtp({
    required String email,
    required String token,
    required String type,
  });

  Future<Either<Failure, UserProfile>> updatePassword({
    required String newPassword,
    String? recoveryAccessToken,
    String? recoveryRefreshToken,
  });

  Future<Either<Failure, void>> signOut();

  Future<Either<Failure, UserProfile>> getCurrentUser();

  Future<Either<Failure, UserProfile>> updateLocale(String locale);

  Future<Either<Failure, UserProfile>> updateCurrency(String currency);

  Future<Either<Failure, UserProfile>> updateThemePreference(String theme);

  bool get isOfflineSimulated;

  Future<void> setOfflineMode(bool isOffline);

  Future<Either<Failure, void>> syncWithCloud();

  Future<Either<Failure, void>> deleteAccountAndData();

  Future<Either<Failure, List<ReceiptEntity>>> getReceipts({
    String? searchQuery,
    String? categorySlug,
  });

  Future<Either<Failure, ReceiptEntity>> getReceiptById(String id);

Future<Either<Failure, ReceiptEntity>> extractReceiptWithAi({
    required String presetType,
    required bool isOfflineSimulated,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
    String? geminiApiKeyOverride,
    String? localImagePath,
  });

  Future<Either<Failure, ReceiptEntity>> saveVerifiedReceipt(
    ReceiptEntity draft,
  );

  Future<Either<Failure, void>> deleteReceipt(String id);

  Future<Either<Failure, AnalyticsSummary>> getAnalyticsSummary(
    AnalyticsPeriod period, {
    DateTime? referenceDate,
  });

  Future<Either<Failure, ProductPriceHistory>> getProductPriceHistory(
    String normalizedName,
  );

  Future<Either<Failure, ProductPriceHistory>> togglePriceAlert(
    String normalizedName,
  );

  Future<Either<Failure, List<BudgetEntity>>> getBudgets();

  Future<Either<Failure, List<BudgetEntity>>> upsertBudget({
    required String categorySlug,
    required int monthlyLimitCents,
    required int alertThresholdPercent,
  });

  Future<Either<Failure, String>> exportReceiptsCsv({
    String? categorySlug,
    bool deductibleOnly = false,
  });

  Future<Either<Failure, List<ReceiptEntity>>> loadDemoSampleReceipts();

  Future<Either<Failure, List<ReceiptEntity>>> materializeRecurringReceipts({
    DateTime? now,
  });

  Future<Either<Failure, void>> setRecurringSeriesActive({
    required String seriesId,
    required bool isActive,
  });

  Future<Either<Failure, ReceiptEntity>> upsertRecurringExpense({
    String? seriesId,
    required String merchantName,
    required String categorySlug,
    required int amountCents,
    required int dayOfMonth,
    required bool isDeductible,
    DateTime? referenceNow,
  });
}
