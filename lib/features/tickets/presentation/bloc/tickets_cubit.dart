import 'dart:async';
import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../domain/entities/ticket_entities.dart';
import '../../domain/repositories/ticket_repository.dart';
import '../../domain/usecases/build_recurring_series_usecase.dart';

enum TicketsStatus { initial, loading, ready, scanningAi, saving, failure }

final class TicketsState extends Equatable {
  const TicketsState({
    required this.status,
    required this.isAuthenticated,
    required this.user,
    required this.receipts,
    required this.searchResults,
    required this.searchQuery,
    required this.selectedCategoryFilter,
    required this.activeDraft,
    required this.selectedReceipt,
    required this.analyticsSummary,
    required this.selectedPeriod,
    required this.activePriceHistory,
    required this.budgets,
    this.recurringSeries = const <RecurringExpenseEntity>[],
    required this.lastExportedCsv,
    required this.isOfflineSimulated,
    required this.hasGeminiKeyConfigured,
    this.errorMessage,
    this.failure,
  });

  factory TicketsState.initial() {
    return const TicketsState(
      status: TicketsStatus.initial,
      isAuthenticated: false,
      user: UserProfile(
        id: '',
        email: '',
        displayName: '',
        preferredLocale: 'es',
        defaultCurrency: 'EUR',
        planTier: 'free',
      ),
      receipts: <ReceiptEntity>[],
      searchResults: <ReceiptEntity>[],
      searchQuery: '',
      selectedCategoryFilter: null,
      activeDraft: null,
      selectedReceipt: null,
      analyticsSummary: null,
      selectedPeriod: AnalyticsPeriod.month,
      activePriceHistory: null,
      budgets: <BudgetEntity>[],
      recurringSeries: <RecurringExpenseEntity>[],
      lastExportedCsv: null,
      isOfflineSimulated: false,
      hasGeminiKeyConfigured: false,
    );
  }

  final TicketsStatus status;
  final bool isAuthenticated;
  final UserProfile user;
  final List<ReceiptEntity> receipts;
  final List<ReceiptEntity> searchResults;
  final String searchQuery;
  final String? selectedCategoryFilter;
  final ReceiptEntity? activeDraft;
  final ReceiptEntity? selectedReceipt;
  final AnalyticsSummary? analyticsSummary;
  final AnalyticsPeriod selectedPeriod;
  final ProductPriceHistory? activePriceHistory;
  final List<BudgetEntity> budgets;
  final List<RecurringExpenseEntity> recurringSeries;
  final String? lastExportedCsv;
  final bool isOfflineSimulated;
  final bool hasGeminiKeyConfigured;
  final String? errorMessage;
  final Failure? failure;

  TicketsState copyWith({
    TicketsStatus? status,
    bool? isAuthenticated,
    UserProfile? user,
    List<ReceiptEntity>? receipts,
    List<ReceiptEntity>? searchResults,
    String? searchQuery,
    String? selectedCategoryFilter,
    bool clearCategoryFilter = false,
    ReceiptEntity? activeDraft,
    bool clearDraft = false,
    ReceiptEntity? selectedReceipt,
    bool clearSelectedReceipt = false,
    AnalyticsSummary? analyticsSummary,
    AnalyticsPeriod? selectedPeriod,
    ProductPriceHistory? activePriceHistory,
    List<BudgetEntity>? budgets,
    List<RecurringExpenseEntity>? recurringSeries,
    String? lastExportedCsv,
    bool? isOfflineSimulated,
    bool? hasGeminiKeyConfigured,
    String? errorMessage,
    Failure? failure,
    bool clearError = false,
  }) {
    return TicketsState(
      status: status ?? this.status,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      receipts: receipts ?? this.receipts,
      searchResults: searchResults ?? this.searchResults,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryFilter: clearCategoryFilter
          ? null
          : (selectedCategoryFilter ?? this.selectedCategoryFilter),
      activeDraft: clearDraft ? null : (activeDraft ?? this.activeDraft),
      selectedReceipt: clearSelectedReceipt
          ? null
          : (selectedReceipt ?? this.selectedReceipt),
      analyticsSummary: analyticsSummary ?? this.analyticsSummary,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      activePriceHistory: activePriceHistory ?? this.activePriceHistory,
      budgets: budgets ?? this.budgets,
      recurringSeries: recurringSeries ?? this.recurringSeries,
      lastExportedCsv: lastExportedCsv ?? this.lastExportedCsv,
      isOfflineSimulated: isOfflineSimulated ?? this.isOfflineSimulated,
      hasGeminiKeyConfigured:
          hasGeminiKeyConfigured ?? this.hasGeminiKeyConfigured,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      failure: clearError ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    status,
    isAuthenticated,
    user,
    receipts,
    searchResults,
    searchQuery,
    selectedCategoryFilter,
    activeDraft,
    selectedReceipt,
    analyticsSummary,
    selectedPeriod,
    activePriceHistory,
    budgets,
    recurringSeries,
    lastExportedCsv,
    isOfflineSimulated,
    hasGeminiKeyConfigured,
    errorMessage,
    failure,
  ];
}

final class TicketsCubit extends Cubit<TicketsState> {
  TicketsCubit(
    this._repository, {
    ConnectivityService? connectivityService,
    BuildRecurringSeriesUseCase? buildRecurringSeriesUseCase,
  }) : _connectivity = connectivityService ?? DeviceConnectivityService(),
       _buildRecurringSeries =
           buildRecurringSeriesUseCase ?? const BuildRecurringSeriesUseCase(),
       super(TicketsState.initial());

  final TicketRepository _repository;
  final ConnectivityService _connectivity;
  final BuildRecurringSeriesUseCase _buildRecurringSeries;
  StreamSubscription<bool>? _connectivitySub;
  Timer? _autoSyncTimer;

  bool get _isFlutterTest =>
      !identical(0, 0.0) &&
      Zone.current[#flutter.test] != null;
  static const String _kGeminiKeyPrefsKey = 'kesta_gemini_api_key_v1';
  static const String _kOnboardingSeenPrefsKey = 'kesta_onboarding_seen_v1';
  static const String _kDefaultGeminiKey = '';

  /// Hybrid first-install / first-login detection:
  /// - Returns `false` if already seen on this device (`SharedPreferences`).
  /// - Returns `false` if the user already has synced receipts (reinstall / new phone)
  ///   and marks local flag as seen.
  /// - Returns `true` for genuinely new installs with an empty account.
  Future<bool> shouldShowOnboarding() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_kOnboardingSeenPrefsKey) == true) {
        return false;
      }
      if (state.receipts.isNotEmpty) {
        await prefs.setBool(_kOnboardingSeenPrefsKey, true);
        return false;
      }
      return true;
    } catch (_) {
      return state.receipts.isEmpty;
    }
  }

  Future<void> markOnboardingCompleted() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kOnboardingSeenPrefsKey, true);
    } catch (_) {}
  }

  void _ensureConnectivityListener() {
    if (_connectivitySub != null) return;
    _connectivitySub = _connectivity.onOnlineStatusChanged.listen(
      (bool isOnline) {
        final bool nextOffline = !isOnline;
        if (state.isOfflineSimulated != nextOffline) {
          toggleOfflineMode(nextOffline);
        }
      },
      onError: (Object _) {},
    );
  }

  @override
  Future<void> close() async {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    return super.close();
  }

  void startPeriodicSync() {
    if (_autoSyncTimer != null || _isFlutterTest) return;
    _autoSyncTimer = Timer.periodic(
      const Duration(seconds: 45),
      (_) => unawaited(syncWithCloud()),
    );
  }

  Future<void> syncWithCloud() async {
    if (!state.isAuthenticated || state.isOfflineSimulated) return;
    final Either<Failure, void> syncRes = await _repository.syncWithCloud();
    await syncRes.fold(
      (Failure failure) async {
        if (failure.code == AppErrorCode.authSessionExpired) {
          final String currentLocale = state.user.preferredLocale;
          emit(
            TicketsState.initial().copyWith(
              status: TicketsStatus.failure,
              isAuthenticated: false,
              user: TicketsState.initial().user.copyWith(
                preferredLocale: currentLocale,
              ),
              isOfflineSimulated: state.isOfflineSimulated,
              hasGeminiKeyConfigured: state.hasGeminiKeyConfigured,
              errorMessage: failure.message,
              failure: failure,
            ),
          );
        }
      },
      (_) async {
        await _repository.materializeRecurringReceipts();
        final Either<Failure, List<ReceiptEntity>> receiptsRes =
            await _repository.getReceipts();
        final Either<Failure, AnalyticsSummary> analyticsRes =
            await _repository.getAnalyticsSummary(
          state.selectedPeriod,
          referenceDate: state.analyticsSummary?.referenceDate,
        );
        final Either<Failure, List<BudgetEntity>> budgetsRes =
            await _repository.getBudgets();
        if (isClosed) return;
        final List<ReceiptEntity> list =
            receiptsRes.getOrElse((_) => state.receipts);
        final List<RecurringExpenseEntity> recurringSeries =
            _buildRecurringSeries(list);
        final AnalyticsSummary? summary = analyticsRes.fold(
          (_) => state.analyticsSummary,
          (AnalyticsSummary s) => s,
        );
        final List<BudgetEntity> budgets =
            budgetsRes.getOrElse((_) => state.budgets);
        final String? selectedId = state.selectedReceipt?.id;
        final ReceiptEntity? refreshedSelected = selectedId != null
            ? list
                .where((ReceiptEntity r) => r.id == selectedId)
                .firstOrNull
            : null;
        emit(
          state.copyWith(
            receipts: list,
            searchResults: list,
            analyticsSummary: summary,
            budgets: budgets,
            recurringSeries: recurringSeries,
            selectedReceipt: refreshedSelected,
            clearSelectedReceipt: selectedId != null && refreshedSelected == null,
          ),
        );
      },
    );
  }

  Future<void> initialize({DateTime? analyticsReferenceDate}) async {
    _ensureConnectivityListener();
    emit(state.copyWith(status: TicketsStatus.loading, clearError: true));
    final Either<Failure, UserProfile> userRes =
        await _repository.getCurrentUser();
    await _repository.materializeRecurringReceipts();
    final Either<Failure, List<ReceiptEntity>> receiptsRes =
        await _repository.getReceipts();
    final Either<Failure, AnalyticsSummary> analyticsRes =
        await _repository.getAnalyticsSummary(
          state.selectedPeriod,
          referenceDate:
              analyticsReferenceDate ?? state.analyticsSummary?.referenceDate,
        );
    final Either<Failure, List<BudgetEntity>> budgetsRes =
        await _repository.getBudgets();

    final bool hasKey = const String.fromEnvironment(
          'GEMINI_API_KEY',
          defaultValue: _kDefaultGeminiKey,
        ).isNotEmpty;

    final bool deviceOnline = await _connectivity.isOnline();
    final bool isOffline = !deviceOnline || _repository.isOfflineSimulated;
    if (!deviceOnline && !_repository.isOfflineSimulated) {
      await _repository.setOfflineMode(true);
    }

    final UserProfile user = userRes.getOrElse((_) => state.user);
    final List<ReceiptEntity> list = receiptsRes.getOrElse(
      (_) => <ReceiptEntity>[],
    );
    final List<RecurringExpenseEntity> recurringSeries =
        _buildRecurringSeries(list);
    final AnalyticsSummary? summary = analyticsRes.fold(
      (_) => null,
      (AnalyticsSummary s) => s,
    );
    final List<BudgetEntity> budgets = budgetsRes.getOrElse(
      (_) => <BudgetEntity>[],
    );

    final String? previousSelectedId = state.selectedReceipt?.id;
    final ReceiptEntity? preservedSelected = previousSelectedId != null
        ? list.where((ReceiptEntity r) => r.id == previousSelectedId).firstOrNull
        : null;
    final ReceiptEntity? nextSelected =
        preservedSelected ?? (list.isNotEmpty ? list.first : null);

    emit(
      state.copyWith(
        status: TicketsStatus.ready,
        isAuthenticated: user.email.isNotEmpty,
        user: user,
        receipts: list,
        searchResults: list,
        selectedReceipt: nextSelected,
        clearSelectedReceipt: nextSelected == null,
        analyticsSummary: summary,
        budgets: budgets,
        recurringSeries: recurringSeries,
        isOfflineSimulated: isOffline,
        hasGeminiKeyConfigured: hasKey,
      ),
    );
  }

  Future<void> saveGeminiApiKey(String apiKey) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kGeminiKeyPrefsKey, apiKey.trim());
    } catch (_) {}
    emit(
      state.copyWith(
        hasGeminiKeyConfigured: apiKey.trim().isNotEmpty,
        clearError: true,
      ),
    );
  }

  Future<void> loadDemoData() async {
    emit(state.copyWith(status: TicketsStatus.loading, clearError: true));
    await _repository.loadDemoSampleReceipts();
    await initialize();
  }

  Future<void> signIn({
    required String email,
    required String provider,
    String? password,
    bool isSignUp = false,
    String? fullName,
    String? nonce,
  }) async {
    if (state.isOfflineSimulated) {
      const NetworkFailure offlineAuth = NetworkFailure(
        'No se puede iniciar sesión ni crear una cuenta porque no hay conexión a internet.',
        AppErrorCode.authOffline,
      );
      emit(
        state.copyWith(
          status: TicketsStatus.failure,
          errorMessage: offlineAuth.message,
          failure: offlineAuth,
        ),
      );
      return;
    }
    emit(state.copyWith(status: TicketsStatus.loading, clearError: true));
    final Either<Failure, UserProfile> result = await _repository.signIn(
      email: email,
      provider: provider,
      password: password,
      isSignUp: isSignUp,
      fullName: fullName,
      nonce: nonce,
    );
    await result.fold(
      (Failure failure) async {
        emit(
          state.copyWith(
            status: TicketsStatus.failure,
            errorMessage: failure.message,
            failure: failure,
          ),
        );
      },
      (UserProfile profile) async {
        emit(state.copyWith(isAuthenticated: true, user: profile));
        await initialize();
      },
    );
  }

  Future<bool> completeAuthCallback({
    required String accessToken,
    String? refreshToken,
  }) async {
    emit(state.copyWith(status: TicketsStatus.loading, clearError: true));
    final Either<Failure, UserProfile> result =
        await _repository.completeAuthCallback(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    return result.fold(
      (Failure failure) {
        emit(
          state.copyWith(
            status: TicketsStatus.failure,
            errorMessage: failure.message,
            failure: failure,
          ),
        );
        return false;
      },
      (UserProfile profile) async {
        emit(state.copyWith(isAuthenticated: true, user: profile));
        await initialize();
        return true;
      },
    );
  }

  Future<Either<Failure, void>> resendConfirmationEmail(String email) async {
    if (state.isOfflineSimulated) {
      return const Left<Failure, void>(
        NetworkFailure(
          'No se puede enviar el correo porque no hay conexión a internet.',
          AppErrorCode.authOffline,
        ),
      );
    }
    return _repository.resendConfirmationEmail(email);
  }

  Future<Either<Failure, void>> requestPasswordReset(String email) async {
    if (state.isOfflineSimulated) {
      return const Left<Failure, void>(
        NetworkFailure(
          'No se puede enviar el correo porque no hay conexión a internet.',
          AppErrorCode.authOffline,
        ),
      );
    }
    emit(state.copyWith(status: TicketsStatus.loading, clearError: true));
    final Either<Failure, void> res =
        await _repository.requestPasswordReset(email);
    res.fold(
      (Failure f) => emit(
        state.copyWith(
          status: TicketsStatus.failure,
          errorMessage: f.message,
          failure: f,
        ),
      ),
      (_) => emit(state.copyWith(status: TicketsStatus.ready, clearError: true)),
    );
    return res;
  }

  Future<Either<Failure, UserProfile>> verifyEmailOtp({
    required String email,
    required String token,
    required String type,
  }) async {
    if (state.isOfflineSimulated) {
      return const Left<Failure, UserProfile>(
        NetworkFailure(
          'No se puede verificar el código porque no hay conexión a internet.',
          AppErrorCode.authOffline,
        ),
      );
    }
    emit(state.copyWith(status: TicketsStatus.loading, clearError: true));
    final Either<Failure, UserProfile> res = await _repository.verifyEmailOtp(
      email: email,
      token: token,
      type: type,
    );
    await res.fold(
      (Failure f) async {
        emit(
          state.copyWith(
            status: TicketsStatus.failure,
            errorMessage: f.message,
            failure: f,
          ),
        );
      },
      (UserProfile profile) async {
        if (type == 'signup') {
          emit(state.copyWith(isAuthenticated: true, user: profile));
          await initialize();
        } else {
          emit(state.copyWith(status: TicketsStatus.ready, clearError: true));
        }
      },
    );
    return res;
  }

  Future<bool> updatePassword({
    required String newPassword,
    String? recoveryAccessToken,
    String? recoveryRefreshToken,
  }) async {
    if (state.isOfflineSimulated) {
      const NetworkFailure offline = NetworkFailure(
        'No se puede actualizar la contraseña sin conexión a internet.',
        AppErrorCode.authOffline,
      );
      emit(
        state.copyWith(
          status: TicketsStatus.failure,
          errorMessage: offline.message,
          failure: offline,
        ),
      );
      return false;
    }
    emit(state.copyWith(status: TicketsStatus.loading, clearError: true));
    final Either<Failure, UserProfile> res = await _repository.updatePassword(
      newPassword: newPassword,
      recoveryAccessToken: recoveryAccessToken,
      recoveryRefreshToken: recoveryRefreshToken,
    );
    return res.fold(
      (Failure f) {
        emit(
          state.copyWith(
            status: TicketsStatus.failure,
            errorMessage: f.message,
            failure: f,
          ),
        );
        return false;
      },
      (UserProfile profile) async {
        emit(state.copyWith(isAuthenticated: true, user: profile));
        await initialize();
        return true;
      },
    );
  }

  void clearAuthError() {
    emit(state.copyWith(status: TicketsStatus.ready, clearError: true));
  }

  Future<void> signOut() async {
    final String currentLocale = state.user.preferredLocale;
    await _repository.signOut();
    emit(
      TicketsState.initial().copyWith(
        status: TicketsStatus.ready,
        user: TicketsState.initial().user.copyWith(
          preferredLocale: currentLocale,
        ),
        isOfflineSimulated: state.isOfflineSimulated,
        hasGeminiKeyConfigured: state.hasGeminiKeyConfigured,
      ),
    );
  }

  Future<void> deleteAccount() async {
    await _repository.deleteAccountAndData();
    emit(
      TicketsState.initial().copyWith(
        status: TicketsStatus.ready,
        isOfflineSimulated: state.isOfflineSimulated,
        hasGeminiKeyConfigured: state.hasGeminiKeyConfigured,
      ),
    );
  }

  void toggleOfflineMode(bool isOffline) {
    _repository.setOfflineMode(isOffline);
    emit(state.copyWith(isOfflineSimulated: isOffline, clearError: true));
    if (!isOffline) {
      unawaited(initialize());
    }
  }

  Future<void> changeCurrency(String currency) async {
    final Either<Failure, UserProfile> res =
        await _repository.updateCurrency(currency);
    res.fold(
      (_) {},
      (UserProfile u) => emit(state.copyWith(user: u)),
    );
  }

  Future<void> changeThemePreference(String theme) async {
    final Either<Failure, UserProfile> res =
        await _repository.updateThemePreference(theme);
    res.fold(
      (_) {},
      (UserProfile u) => emit(state.copyWith(user: u)),
    );
  }

  Future<bool> scanReceiptWithAi({
    String presetType = 'shopping',
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
    String? localImagePath,
  }) async {
    emit(state.copyWith(status: TicketsStatus.scanningAi, clearError: true));
    final Either<Failure, ReceiptEntity> result = await _repository
        .extractReceiptWithAi(
          presetType: presetType,
          isOfflineSimulated: state.isOfflineSimulated,
          imageBytes: imageBytes,
          mimeType: mimeType,
          localImagePath: localImagePath,
        );
    return result.fold(
      (Failure failure) {
        emit(
          state.copyWith(
            status: TicketsStatus.failure,
            errorMessage: failure.message,
            failure: failure,
          ),
        );
        return false;
      },
      (ReceiptEntity draft) {
        emit(
          state.copyWith(status: TicketsStatus.ready, activeDraft: draft),
        );
        return true;
      },
    );
  }

  void startManualReceiptDraft() {
    final DateTime now = DateTime.now();
    final ReceiptEntity draft = ReceiptEntity(
      id: 'rcp-manual-${now.millisecondsSinceEpoch}',
      merchantName: 'Supermercado',
      categorySlug: 'supermarket',
      categoryName: 'Supermercado',
      purchaseDate: DateTime(now.year, now.month, now.day),
      totalCents: 100,
      currency: state.user.defaultCurrency,
      isDeductible: false,
      taxBreakdown: const <TaxBreakdownLine>[],
      items: <ReceiptLineItem>[
        ReceiptLineItem(
          id: 'itm-manual-${now.microsecondsSinceEpoch}',
          lineIndex: 1,
          rawName: 'Producto 1',
          normalizedName: 'producto 1',
          quantity: 1,
          unitPriceCents: 100,
          weightKg: 0,
          pricePerKgCents: 0,
          totalPriceCents: 100,
        ),
      ],
    );
    emit(state.copyWith(status: TicketsStatus.ready, activeDraft: draft, clearError: true));
  }

  void startEditingExisting(ReceiptEntity receipt) {
    emit(state.copyWith(activeDraft: receipt, clearError: true));
  }

  void updateDraftDate(DateTime date) {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null) return;
    emit(
      state.copyWith(
        activeDraft: draft.copyWith(
          purchaseDate: date,
          recurringDay: draft.isRecurring ? date.day : draft.recurringDay,
        ),
      ),
    );
  }

  void updateDraftMerchant(String merchant) {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null) return;
    emit(state.copyWith(activeDraft: draft.copyWith(merchantName: merchant)));
  }

  void updateDraftCategory(String categorySlug) {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null) return;
    emit(
      state.copyWith(
        activeDraft: draft.copyWith(
          categorySlug: categorySlug,
          categoryName: categoryLabelForSlug(categorySlug),
        ),
      ),
    );
  }

  void updateDraftDeductible(bool isDeductible) {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null) return;
    emit(
      state.copyWith(
        activeDraft: draft.copyWith(isDeductible: isDeductible),
      ),
    );
  }

  void updateDraftRecurring(bool isRecurring) {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null) return;
    final String? existingSeriesId =
        (draft.recurringSeriesId ?? '').trim().isNotEmpty
            ? draft.recurringSeriesId
            : null;
    emit(
      state.copyWith(
        activeDraft: draft.copyWith(
          isRecurring: isRecurring,
          recurringSeriesId: isRecurring
              ? (existingSeriesId ?? draft.id)
              : draft.recurringSeriesId,
          recurringDay: isRecurring
              ? draft.purchaseDate.day
              : draft.recurringDay,
          isRecurringActive: isRecurring,
        ),
      ),
    );
  }

  void addDraftLineItem() {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null) return;
    final int nextIdx = draft.items.length + 1;
    final String defaultName = 'Nuevo producto #$nextIdx';
    final List<ReceiptLineItem> updated = <ReceiptLineItem>[
      ...draft.items,
      ReceiptLineItem(
        id: 'itm-new-${DateTime.now().microsecondsSinceEpoch}',
        lineIndex: nextIdx,
        rawName: defaultName,
        normalizedName: normalizeProductName(defaultName),
        quantity: 1,
        unitPriceCents: 100,
        weightKg: 0,
        pricePerKgCents: 0,
        totalPriceCents: 100,
      ),
    ];
    final int sum = updated.fold<int>(
      0,
      (int acc, ReceiptLineItem e) => acc + e.totalPriceCents,
    );
    emit(
      state.copyWith(
        activeDraft: draft.copyWith(
          items: updated,
          totalCents: sum,
          taxBreakdown: const <TaxBreakdownLine>[],
        ),
      ),
    );
  }

  void updateDraftLineItem(int index, ReceiptLineItem updatedItem) {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null || index < 0 || index >= draft.items.length) return;
    final List<ReceiptLineItem> updated = List<ReceiptLineItem>.of(draft.items);
    final String normalized = updatedItem.normalizedName.trim().isNotEmpty
        ? normalizeProductName(updatedItem.normalizedName)
        : normalizeProductName(updatedItem.rawName);
    updated[index] = updatedItem.copyWith(normalizedName: normalized);
    final int sum = updated.fold<int>(
      0,
      (int acc, ReceiptLineItem e) => acc + e.totalPriceCents,
    );
    emit(
      state.copyWith(
        activeDraft: draft.copyWith(
          items: updated,
          totalCents: sum,
          taxBreakdown: sum != draft.totalCents
              ? const <TaxBreakdownLine>[]
              : draft.taxBreakdown,
        ),
      ),
    );
  }

  void removeDraftLineItem(int index) {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null || index < 0 || index >= draft.items.length) return;
    final List<ReceiptLineItem> updated = List<ReceiptLineItem>.of(draft.items)
      ..removeAt(index);
    for (int i = 0; i < updated.length; i++) {
      updated[i] = updated[i].copyWith(lineIndex: i + 1);
    }
    final int sum = updated.fold<int>(
      0,
      (int acc, ReceiptLineItem e) => acc + e.totalPriceCents,
    );
    emit(
      state.copyWith(
        activeDraft: draft.copyWith(
          items: updated,
          totalCents: sum,
          taxBreakdown: const <TaxBreakdownLine>[],
        ),
      ),
    );
  }

  Future<bool> saveDraftReceipt() async {
    final ReceiptEntity? draft = state.activeDraft;
    if (draft == null) return false;
    emit(state.copyWith(status: TicketsStatus.saving, clearError: true));
    final Either<Failure, ReceiptEntity> result =
        await _repository.saveVerifiedReceipt(draft);
    return result.fold(
      (Failure failure) {
        emit(
          state.copyWith(
            status: TicketsStatus.failure,
            errorMessage: failure.message,
            failure: failure,
          ),
        );
        return false;
      },
      (ReceiptEntity saved) async {
        emit(state.copyWith(selectedReceipt: saved, clearDraft: true));
        await initialize(
          analyticsReferenceDate: DateTime(
            saved.purchaseDate.year,
            saved.purchaseDate.month,
          ),
        );
        return true;
      },
    );
  }

  Future<void> selectReceipt(String id) async {
    final Either<Failure, ReceiptEntity> res =
        await _repository.getReceiptById(id);
    res.fold(
      (Failure f) => emit(state.copyWith(errorMessage: f.message, failure: f)),
      (ReceiptEntity r) => emit(state.copyWith(selectedReceipt: r)),
    );
  }

  Future<void> deleteReceipt(String id) async {
    await _repository.deleteReceipt(id);
    await initialize();
  }

  Future<void> searchReceipts(String query, {String? categorySlug}) async {
    final Either<Failure, List<ReceiptEntity>> res = await _repository
        .getReceipts(
          searchQuery: query,
          categorySlug: categorySlug ?? state.selectedCategoryFilter,
        );
    res.fold(
      (Failure f) => emit(state.copyWith(errorMessage: f.message, failure: f)),
      (List<ReceiptEntity> list) => emit(
        state.copyWith(
          searchQuery: query,
          selectedCategoryFilter: categorySlug ?? state.selectedCategoryFilter,
          searchResults: list,
        ),
      ),
    );
  }

  Future<void> clearCategoryFilter() async {
    emit(state.copyWith(clearCategoryFilter: true));
    await searchReceipts(state.searchQuery);
  }

  Future<void> changeAnalyticsPeriod(
    AnalyticsPeriod period, {
    DateTime? referenceDate,
  }) async {
    final Either<Failure, AnalyticsSummary> res =
        await _repository.getAnalyticsSummary(
          period,
          referenceDate: referenceDate,
        );
    res.fold(
      (Failure f) => emit(state.copyWith(errorMessage: f.message, failure: f)),
      (AnalyticsSummary s) =>
          emit(state.copyWith(selectedPeriod: period, analyticsSummary: s)),
    );
  }

  Future<void> previousAnalyticsMonth() async {
    final DateTime currentRef =
        state.analyticsSummary?.referenceDate ?? DateTime.now();
    final DateTime prev = DateTime(currentRef.year, currentRef.month - 1);
    await changeAnalyticsPeriod(AnalyticsPeriod.month, referenceDate: prev);
  }

  Future<void> nextAnalyticsMonth() async {
    final DateTime currentRef =
        state.analyticsSummary?.referenceDate ?? DateTime.now();
    final DateTime next = DateTime(currentRef.year, currentRef.month + 1);
    await changeAnalyticsPeriod(AnalyticsPeriod.month, referenceDate: next);
  }

  Future<void> selectAnalyticsMonth(DateTime month) async {
    await changeAnalyticsPeriod(AnalyticsPeriod.month, referenceDate: month);
  }

  Future<void> loadProductPriceHistory(String normalizedName) async {
    final Either<Failure, ProductPriceHistory> res =
        await _repository.getProductPriceHistory(normalizedName);
    res.fold(
      (Failure f) => emit(state.copyWith(errorMessage: f.message, failure: f)),
      (ProductPriceHistory history) =>
          emit(state.copyWith(activePriceHistory: history)),
    );
  }

  Future<void> togglePriceDropAlert(String normalizedName) async {
    final Either<Failure, ProductPriceHistory> res =
        await _repository.togglePriceAlert(normalizedName);
    res.fold(
      (Failure f) => emit(state.copyWith(errorMessage: f.message, failure: f)),
      (ProductPriceHistory history) =>
          emit(state.copyWith(activePriceHistory: history)),
    );
  }

  Future<void> updateBudgetLimit({
    required String categorySlug,
    required int monthlyLimitCents,
  }) async {
    final Either<Failure, List<BudgetEntity>> res =
        await _repository.upsertBudget(
          categorySlug: categorySlug,
          monthlyLimitCents: monthlyLimitCents,
          alertThresholdPercent: 80,
        );
    res.fold(
      (Failure f) => emit(state.copyWith(errorMessage: f.message, failure: f)),
      (List<BudgetEntity> list) => emit(state.copyWith(budgets: list)),
    );
  }

  Future<bool> saveRecurringExpense({
    String? seriesId,
    required String merchantName,
    required String categorySlug,
    required int amountCents,
    required int dayOfMonth,
    required bool isDeductible,
  }) async {
    emit(state.copyWith(status: TicketsStatus.saving, clearError: true));
    final Either<Failure, ReceiptEntity> result =
        await _repository.upsertRecurringExpense(
          seriesId: seriesId,
          merchantName: merchantName,
          categorySlug: categorySlug,
          amountCents: amountCents,
          dayOfMonth: dayOfMonth,
          isDeductible: isDeductible,
        );
    return result.fold(
      (Failure failure) {
        emit(
          state.copyWith(
            status: TicketsStatus.failure,
            errorMessage: failure.message,
            failure: failure,
          ),
        );
        return false;
      },
      (ReceiptEntity saved) async {
        await initialize(
          analyticsReferenceDate: DateTime(
            saved.purchaseDate.year,
            saved.purchaseDate.month,
          ),
        );
        return true;
      },
    );
  }

  Future<void> toggleRecurringSeriesActive(
    String seriesId,
    bool isActive,
  ) async {
    final Either<Failure, void> result =
        await _repository.setRecurringSeriesActive(
          seriesId: seriesId,
          isActive: isActive,
        );
    await result.fold(
      (Failure failure) async {
        emit(
          state.copyWith(
            errorMessage: failure.message,
            failure: failure,
          ),
        );
      },
      (_) async {
        await initialize();
      },
    );
  }

  Future<void> changeLocale(String locale) async {
    final Either<Failure, UserProfile> res =
        await _repository.updateLocale(locale);
    res.fold(
      (_) {},
      (UserProfile u) => emit(state.copyWith(user: u)),
    );
  }

  Future<String?> generateCsvExport({bool deductibleOnly = false}) async {
    final Either<Failure, String> res = await _repository.exportReceiptsCsv(
      deductibleOnly: deductibleOnly,
    );
    return res.fold(
      (Failure f) {
        emit(state.copyWith(errorMessage: f.message, failure: f));
        return null;
      },
      (String csv) {
        emit(state.copyWith(lastExportedCsv: csv));
        return csv;
      },
    );
  }
}
