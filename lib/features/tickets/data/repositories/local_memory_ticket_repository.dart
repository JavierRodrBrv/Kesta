import 'dart:convert';
import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../domain/entities/ticket_entities.dart';
import '../../domain/repositories/ticket_repository.dart';
import '../../domain/usecases/materialize_recurring_receipts_usecase.dart';

/// Persistent local repository backed by `SharedPreferences` on disk, with optional
/// in-memory seed mode for deterministic tests (`useSeedData: true` by default in unit tests,
/// `useSeedData: false` in real app execution so the user starts with 0 hardcoded tickets).
final class LocalMemoryTicketRepository implements TicketRepository {
  LocalMemoryTicketRepository({this.useSeedData = true}) {
    final String initialLocale =
        useSeedData ? 'es' : detectDeviceLocaleCode();
    _user = UserProfile(
      id: useSeedData ? 'usr-01' : '',
      email: useSeedData ? 'alex.rivera@ejemplo.es' : '',
      displayName: useSeedData ? 'Alex Rivera' : 'Mi Cuenta',
      preferredLocale: initialLocale,
      defaultCurrency: 'EUR',
      planTier: 'free',
    );
    if (useSeedData) {
      _populateDemoData();
    }
  }

  String get currentLocale => _user.preferredLocale;

  final bool useSeedData;
  static const String _kReceiptsPrefsKey = 'kesta_local_receipts_v1';
  static const String _kUserPrefsKey = 'kesta_local_user_v1';
  static const String _kBudgetsPrefsKey = 'kesta_local_budgets_v1';
  static const String _kBudgetThresholdsPrefsKey =
      'kesta_local_budget_thresholds_v1';
  static const String _kAlertsPrefsKey = 'kesta_local_alerts_v1';
  static const String _kOfflinePrefsKey = 'kesta_local_offline_v1';
  static const MaterializeRecurringReceiptsUseCase _materializer =
      MaterializeRecurringReceiptsUseCase();

  late UserProfile _user;
  bool _isOfflineSimulated = false;
  int _recurringSeriesSeq = 0;

  @override
  bool get isOfflineSimulated => _isOfflineSimulated;

  @override
  Future<void> setOfflineMode(bool isOffline) async {
    _isOfflineSimulated = isOffline;
    await _persistToDisk();
  }

  @override
  Future<Either<Failure, void>> syncWithCloud() async =>
      const Right<Failure, void>(null);

  final List<ReceiptEntity> _receipts = <ReceiptEntity>[];
  final Map<String, bool> _priceAlerts = <String, bool>{
    'ac. oliva suave 1l': true,
    'aguacate pieza': false,
    'decoración': false,
  };
  final Map<String, int> _budgetLimitsCents = <String, int>{
    'global': 45000, // 450,00 €
    'supermarket': 26000, // 260,00 €
    'shopping': 8000, // 80,00 €
    'restaurant': 11000, // 110,00 €
    'other': 10000, // 100,00 €
  };
  final Map<String, int> _budgetThresholds = <String, int>{};

  String _userReceiptsPrefsKey(String userId) {
    if (userId.isEmpty) return _kReceiptsPrefsKey;
    final String cleanId = userId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 'kesta_user_receipts_v2_$cleanId';
  }

  /// Loads persisted user, receipts, budgets, and alerts from device disk (`SharedPreferences`).
  Future<void> hydrateFromDisk() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? rawUser = prefs.getString(_kUserPrefsKey);
      if (rawUser != null && rawUser.isNotEmpty) {
        _user = UserProfile.fromJson(
          jsonDecode(rawUser) as Map<String, dynamic>,
        );
      }
      final String userKey = _userReceiptsPrefsKey(_user.id);
      final String? rawReceipts = prefs.getString(userKey) ??
          (_user.id.isEmpty ? null : prefs.getString(_kReceiptsPrefsKey));
      if (rawReceipts != null && rawReceipts.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(rawReceipts) as List<dynamic>;
        _receipts
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(ReceiptEntity.fromJson),
          );
      } else {
        _receipts.clear();
      }
      final String? rawBudgets = prefs.getString(_kBudgetsPrefsKey);
      if (rawBudgets != null && rawBudgets.isNotEmpty) {
        final Map<String, dynamic> map =
            jsonDecode(rawBudgets) as Map<String, dynamic>;
        map.forEach((String k, dynamic v) {
          if (v is num) _budgetLimitsCents[k] = v.toInt();
        });
      }
      final String? rawThresholds = prefs.getString(_kBudgetThresholdsPrefsKey);
      if (rawThresholds != null && rawThresholds.isNotEmpty) {
        final Map<String, dynamic> map =
            jsonDecode(rawThresholds) as Map<String, dynamic>;
        map.forEach((String k, dynamic v) {
          if (v is num) _budgetThresholds[k] = v.toInt().clamp(1, 100);
        });
      }
      final String? rawAlerts = prefs.getString(_kAlertsPrefsKey);
      if (rawAlerts != null && rawAlerts.isNotEmpty) {
        final Map<String, dynamic> map =
            jsonDecode(rawAlerts) as Map<String, dynamic>;
        map.forEach((String k, dynamic v) {
          if (v is bool) _priceAlerts[normalizeProductName(k)] = v;
        });
      }
      _isOfflineSimulated = prefs.getBool(_kOfflinePrefsKey) ?? false;
    } catch (_) {
      // Ignore disk hydration errors in test environments without platform channels
    }
  }

  Future<void> _persistToDisk() async {
    if (useSeedData) return;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kUserPrefsKey, jsonEncode(_user.toJson()));
      final String userKey = _userReceiptsPrefsKey(_user.id);
      await prefs.setString(
        userKey,
        jsonEncode(
          _receipts.map((ReceiptEntity r) => r.toJson()).toList(),
        ),
      );
      await prefs.setString(_kBudgetsPrefsKey, jsonEncode(_budgetLimitsCents));
      await prefs.setString(
        _kBudgetThresholdsPrefsKey,
        jsonEncode(_budgetThresholds),
      );
      await prefs.setString(_kAlertsPrefsKey, jsonEncode(_priceAlerts));
      await prefs.setBool(_kOfflinePrefsKey, _isOfflineSimulated);
    } catch (_) {}
  }

  Future<void> mergeReceiptsFromCloud(List<ReceiptEntity> cloudList) async {
    final Map<String, ReceiptEntity> map = <String, ReceiptEntity>{};
    for (final ReceiptEntity r in _receipts) {
      map[r.id] = r;
    }
    for (final ReceiptEntity r in cloudList) {
      map[r.id] = r;
    }
    _receipts
      ..clear()
      ..addAll(map.values)
      ..sort((ReceiptEntity a, ReceiptEntity b) => b.purchaseDate.compareTo(a.purchaseDate));
    await _persistToDisk();
  }

  Future<void> replaceAllReceiptsFromCloud(List<ReceiptEntity> cloudList) async {
    _receipts
      ..clear()
      ..addAll(cloudList);
    await _persistToDisk();
  }

  Future<void> saveUserSession(UserProfile profile) async {
    final bool isUserSwitch = _user.id != profile.id;
    _user = profile;
    if (!useSeedData) {
      try {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        if (isUserSwitch) {
          _receipts.clear();
          final String userKey = _userReceiptsPrefsKey(profile.id);
          final String? rawReceipts = prefs.getString(userKey);
          if (rawReceipts != null && rawReceipts.isNotEmpty) {
            final List<dynamic> decoded = jsonDecode(rawReceipts) as List<dynamic>;
            _receipts.addAll(
              decoded
                  .whereType<Map<String, dynamic>>()
                  .map(ReceiptEntity.fromJson),
            );
          }
        }
        await prefs.setString(_kUserPrefsKey, jsonEncode(_user.toJson()));
        final String userKey = _userReceiptsPrefsKey(profile.id);
        await prefs.setString(
          userKey,
          jsonEncode(
            _receipts.map((ReceiptEntity r) => r.toJson()).toList(),
          ),
        );
      } catch (_) {}
    }
  }

  void _populateDemoData() {
    _receipts
      ..clear()
      ..addAll(<ReceiptEntity>[
        ReceiptEntity(
          id: 'rcp-super-01',
          merchantName: 'supermercado s.a.',
          categorySlug: 'supermarket',
          categoryName: 'Supermercado',
          purchaseDate: DateTime(2026, 9, 24),
          totalCents: 2150,
          currency: 'EUR',
          isDeductible: false,
          taxBreakdown: const <TaxBreakdownLine>[
            TaxBreakdownLine(
              ratePercent: 10,
              netCents: 1955,
              vatCents: 195,
              grossCents: 2150,
            ),
          ],
          items: const <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-101',
              lineIndex: 1,
              rawName: 'ac. oliva suave 1l',
              normalizedName: 'ac. oliva suave 1l',
              quantity: 1,
              unitPriceCents: 389,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 389,
            ),
            ReceiptLineItem(
              id: 'itm-102',
              lineIndex: 2,
              rawName: 'aguacate pieza',
              normalizedName: 'aguacate pieza',
              quantity: 1,
              unitPriceCents: 218,
              weightKg: 0.35,
              pricePerKgCents: 623,
              totalPriceCents: 218,
            ),
            ReceiptLineItem(
              id: 'itm-103',
              lineIndex: 3,
              rawName: 'albahaca / cayena',
              normalizedName: 'albahaca / cayena',
              quantity: 1,
              unitPriceCents: 49,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 49,
            ),
            ReceiptLineItem(
              id: 'itm-104',
              lineIndex: 4,
              rawName: 'aldi huevo l, 12u',
              normalizedName: 'aldi huevo l, 12u',
              quantity: 1,
              unitPriceCents: 215,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 215,
            ),
            ReceiptLineItem(
              id: 'itm-105',
              lineIndex: 5,
              rawName: 'berenjena granel',
              normalizedName: 'berenjena granel',
              quantity: 1,
              unitPriceCents: 146,
              weightKg: 0.75,
              pricePerKgCents: 195,
              totalPriceCents: 146,
            ),
            ReceiptLineItem(
              id: 'itm-106',
              lineIndex: 6,
              rawName: 'cebolla 1kg',
              normalizedName: 'cebolla 1kg',
              quantity: 1,
              unitPriceCents: 99,
              weightKg: 1.0,
              pricePerKgCents: 99,
              totalPriceCents: 99,
            ),
            ReceiptLineItem(
              id: 'itm-107',
              lineIndex: 7,
              rawName: 'cebolla roja 500g',
              normalizedName: 'cebolla roja 500g',
              quantity: 1,
              unitPriceCents: 109,
              weightKg: 0.5,
              pricePerKgCents: 218,
              totalPriceCents: 109,
            ),
            ReceiptLineItem(
              id: 'itm-108',
              lineIndex: 8,
              rawName: 'champinon laminado',
              normalizedName: 'champinon laminado',
              quantity: 1,
              unitPriceCents: 125,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 125,
            ),
            ReceiptLineItem(
              id: 'itm-109',
              lineIndex: 9,
              rawName: 'eco platano granel',
              normalizedName: 'eco platano granel',
              quantity: 1,
              unitPriceCents: 182,
              weightKg: 0.8,
              pricePerKgCents: 228,
              totalPriceCents: 182,
            ),
            ReceiptLineItem(
              id: 'itm-110',
              lineIndex: 10,
              rawName: 'eco puerro',
              normalizedName: 'eco puerro',
              quantity: 1,
              unitPriceCents: 299,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 299,
            ),
            ReceiptLineItem(
              id: 'itm-111',
              lineIndex: 11,
              rawName: 'ensalada brotes tiernos',
              normalizedName: 'ensalada brotes tiernos',
              quantity: 2,
              unitPriceCents: 99,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 198,
            ),
          ],
        ),
        ReceiptEntity(
          id: 'rcp-tedi-02',
          merchantName: 'tedi comercio s.l.u.',
          categorySlug: 'shopping',
          categoryName: 'Compras y Hogar',
          purchaseDate: DateTime(2026, 9, 18),
          totalCents: 3355,
          currency: 'EUR',
          isDeductible: true,
          taxBreakdown: const <TaxBreakdownLine>[
            TaxBreakdownLine(
              ratePercent: 21,
              netCents: 2715,
              vatCents: 570,
              grossCents: 3285,
            ),
            TaxBreakdownLine(
              ratePercent: 10,
              netCents: 64,
              vatCents: 6,
              grossCents: 70,
            ),
          ],
          items: const <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-201',
              lineIndex: 1,
              rawName: 'Decoración',
              normalizedName: 'Decoración',
              quantity: 1,
              unitPriceCents: 350,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 350,
            ),
            ReceiptLineItem(
              id: 'itm-202',
              lineIndex: 2,
              rawName: '611 Tueten',
              normalizedName: '611 Tueten',
              quantity: 1,
              unitPriceCents: 35,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 35,
            ),
            ReceiptLineItem(
              id: 'itm-203',
              lineIndex: 3,
              rawName: 'Adornos dec.',
              normalizedName: 'Adornos dec.',
              quantity: 1,
              unitPriceCents: 250,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 250,
            ),
            ReceiptLineItem(
              id: 'itm-204',
              lineIndex: 4,
              rawName: 'Bebidas (IVA reduc)',
              normalizedName: 'Bebidas (IVA reduc)',
              quantity: 1,
              unitPriceCents: 70,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 70,
            ),
          ],
        ),
        ReceiptEntity(
          id: 'rcp-mercado-03',
          merchantName: 'mercado s.a.',
          categorySlug: 'supermarket',
          categoryName: 'Supermercado',
          purchaseDate: DateTime(2026, 9, 10),
          totalCents: 6449,
          currency: 'EUR',
          isDeductible: false,
          taxBreakdown: const <TaxBreakdownLine>[
            TaxBreakdownLine(
              ratePercent: 10,
              netCents: 5863,
              vatCents: 586,
              grossCents: 6449,
            ),
          ],
          items: const <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-301',
              lineIndex: 1,
              rawName: 'ac. oliva suave 1l',
              normalizedName: 'ac. oliva suave 1l',
              quantity: 1,
              unitPriceCents: 445,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 445,
            ),
            ReceiptLineItem(
              id: 'itm-302',
              lineIndex: 2,
              rawName: 'salmón fresco lomo',
              normalizedName: 'salmón fresco lomo',
              quantity: 1,
              unitPriceCents: 1890,
              weightKg: 0.9,
              pricePerKgCents: 2100,
              totalPriceCents: 1890,
            ),
          ],
        ),
        ReceiptEntity(
          id: 'rcp-super-04',
          merchantName: 'supermercado s.a.',
          categorySlug: 'supermarket',
          categoryName: 'Supermercado',
          purchaseDate: DateTime(2026, 8, 19),
          totalCents: 6010,
          currency: 'EUR',
          isDeductible: false,
          taxBreakdown: const <TaxBreakdownLine>[],
          items: const <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-401',
              lineIndex: 1,
              rawName: 'ac. oliva suave 1l',
              normalizedName: 'ac. oliva suave 1l',
              quantity: 1,
              unitPriceCents: 419,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 419,
            ),
          ],
        ),
        ReceiptEntity(
          id: 'rcp-super-05',
          merchantName: 'supermercado s.a.',
          categorySlug: 'supermarket',
          categoryName: 'Supermercado',
          purchaseDate: DateTime(2026, 5, 14),
          totalCents: 6421,
          currency: 'EUR',
          isDeductible: false,
          taxBreakdown: const <TaxBreakdownLine>[],
          items: const <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-501',
              lineIndex: 1,
              rawName: 'ac. oliva suave 1l',
              normalizedName: 'ac. oliva suave 1l',
              quantity: 1,
              unitPriceCents: 475,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 475,
            ),
          ],
        ),
        ReceiptEntity(
          id: 'rcp-bistro-06',
          merchantName: 'bistro central s.l.',
          categorySlug: 'restaurant',
          categoryName: 'Restaurantes y Cafés',
          purchaseDate: DateTime(2026, 9, 4),
          totalCents: 7250,
          currency: 'EUR',
          isDeductible: true,
          taxBreakdown: const <TaxBreakdownLine>[
            TaxBreakdownLine(
              ratePercent: 10,
              netCents: 6591,
              vatCents: 659,
              grossCents: 7250,
            ),
          ],
          items: const <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-601',
              lineIndex: 1,
              rawName: 'menú ejecutivo x2',
              normalizedName: 'menú ejecutivo',
              quantity: 2,
              unitPriceCents: 3625,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 7250,
            ),
          ],
        ),
      ]);
  }

  @override
  Future<Either<Failure, List<ReceiptEntity>>> loadDemoSampleReceipts() async {
    _populateDemoData();
    await _persistToDisk();
    return getReceipts();
  }

  @override
  Future<Either<Failure, UserProfile>> signIn({
    required String email,
    required String provider,
    String? password,
    bool isSignUp = false,
    String? fullName,
    String? nonce,
  }) async {
    if (email.trim().isEmpty && provider == 'email') {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'Introduce un correo electrónico válido.',
          code: AppErrorCode.authInvalidEmail,
        ),
      );
    }
    final String cleanEmail = email.trim().isEmpty
        ? 'usuario@kestaapp.com'
        : email.trim();
    final String rawPart = (fullName != null && fullName.trim().isNotEmpty)
        ? fullName.trim()
        : cleanEmail.split('@').first.replaceAll('.', ' ');
    final String displayName = rawPart.isNotEmpty
        ? rawPart[0].toUpperCase() + rawPart.substring(1)
        : 'Usuario Kesta';
    final UserProfile nextUser = UserProfile(
      id: _user.id.isNotEmpty ? _user.id : 'usr-local-01',
      email: cleanEmail,
      displayName: useSeedData ? 'Alex Rivera' : displayName,
      preferredLocale: _user.preferredLocale,
      defaultCurrency: 'EUR',
      planTier: 'free',
    );
    await saveUserSession(nextUser);
    return Right<Failure, UserProfile>(_user);
  }

  @override
  Future<Either<Failure, UserProfile>> completeAuthCallback({
    required String accessToken,
    String? refreshToken,
  }) async {
    if (accessToken.trim().isEmpty) {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'El enlace de confirmación no es válido o ha caducado.',
          code: AppErrorCode.authGenericFailed,
        ),
      );
    }
    final UserProfile confirmed = UserProfile(
      id: _user.id.isNotEmpty ? _user.id : 'usr-confirmed-01',
      email: _user.email.isNotEmpty ? _user.email : 'usuario@kesta.app',
      displayName:
          _user.displayName.isNotEmpty ? _user.displayName : 'Usuario Kesta',
      preferredLocale: _user.preferredLocale,
      defaultCurrency: _user.defaultCurrency,
      planTier: _user.planTier,
    );
    await saveUserSession(confirmed);
    return Right<Failure, UserProfile>(_user);
  }

  @override
  Future<Either<Failure, void>> resendConfirmationEmail(String email) async {
    if (email.trim().isEmpty) {
      return const Left<Failure, void>(
        ValidationFailure(
          'Introduce un correo electrónico válido.',
          code: AppErrorCode.authInvalidEmail,
        ),
      );
    }
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> requestPasswordReset(String email) async {
    if (email.trim().isEmpty || !email.contains('@')) {
      return const Left<Failure, void>(
        ValidationFailure(
          'Introduce un correo electrónico válido.',
          code: AppErrorCode.authInvalidEmail,
        ),
      );
    }
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, UserProfile>> verifyEmailOtp({
    required String email,
    required String token,
    required String type,
  }) async {
    final String cleanToken = token.trim();
    if (cleanToken.length < 6) {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'El código de 6 dígitos no es válido o ha caducado.',
          code: AppErrorCode.authInvalidOtp,
        ),
      );
    }
    final String cleanEmail = email.trim();
    final UserProfile verified = UserProfile(
      id: _user.id.isNotEmpty ? _user.id : 'usr-otp-01',
      email: cleanEmail.isNotEmpty ? cleanEmail : 'usuario@kesta.app',
      displayName: _user.displayName.isNotEmpty
          ? _user.displayName
          : (cleanEmail.contains('@')
              ? cleanEmail.split('@').first
              : 'Usuario Kesta'),
      preferredLocale: _user.preferredLocale,
      defaultCurrency: _user.defaultCurrency,
      planTier: _user.planTier,
    );
    if (type == 'signup') {
      await saveUserSession(verified);
    }
    return Right<Failure, UserProfile>(verified);
  }

  @override
  Future<Either<Failure, UserProfile>> updatePassword({
    required String newPassword,
    String? recoveryAccessToken,
    String? recoveryRefreshToken,
  }) async {
    if (newPassword.trim().length < 6) {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'La contraseña debe tener al menos 6 caracteres.',
          code: AppErrorCode.authPasswordTooShort,
        ),
      );
    }
    final UserProfile updated = UserProfile(
      id: _user.id.isNotEmpty ? _user.id : 'usr-recovered-01',
      email: _user.email.isNotEmpty ? _user.email : 'usuario@kesta.app',
      displayName:
          _user.displayName.isNotEmpty ? _user.displayName : 'Usuario Kesta',
      preferredLocale: _user.preferredLocale,
      defaultCurrency: _user.defaultCurrency,
      planTier: _user.planTier,
    );
    await saveUserSession(updated);
    return Right<Failure, UserProfile>(_user);
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    if (!useSeedData) {
      _receipts.clear();
      _user = UserProfile(
        id: '',
        email: '',
        displayName: '',
        preferredLocale: _user.preferredLocale,
        defaultCurrency: 'EUR',
        planTier: 'free',
      );
      try {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.remove(_kUserPrefsKey);
      } catch (_) {}
    }
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, UserProfile>> getCurrentUser() async {
    return Right<Failure, UserProfile>(_user);
  }

  @override
  Future<Either<Failure, UserProfile>> updateLocale(String locale) async {
    _user = _user.copyWith(preferredLocale: locale);
    await _persistToDisk();
    return Right<Failure, UserProfile>(_user);
  }

  @override
  Future<Either<Failure, UserProfile>> updateCurrency(String currency) async {
    _user = _user.copyWith(defaultCurrency: currency);
    await _persistToDisk();
    return Right<Failure, UserProfile>(_user);
  }

  @override
  Future<Either<Failure, UserProfile>> updateThemePreference(String theme) async {
    _user = _user.copyWith(themePreference: theme);
    await _persistToDisk();
    return Right<Failure, UserProfile>(_user);
  }

  @override
  Future<Either<Failure, void>> deleteAccountAndData() async {
    final String userReceiptsKey = _userReceiptsPrefsKey(_user.id);
    _receipts.clear();
    _budgetLimitsCents
      ..clear()
      ..addAll(<String, int>{
        'global': 45000,
        'supermarket': 26000,
        'shopping': 8000,
        'restaurant': 11000,
        'other': 10000,
      });
    _budgetThresholds.clear();
    _priceAlerts.clear();
    _isOfflineSimulated = false;
    _user = UserProfile(
      id: '',
      email: '',
      displayName: '',
      preferredLocale: useSeedData ? 'es' : detectDeviceLocaleCode(),
      defaultCurrency: 'EUR',
      planTier: 'free',
    );
    if (!useSeedData) {
      try {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.remove(userReceiptsKey);
        await prefs.remove(_kReceiptsPrefsKey);
        await prefs.remove(_kUserPrefsKey);
        await prefs.remove(_kBudgetsPrefsKey);
        await prefs.remove(_kBudgetThresholdsPrefsKey);
        await prefs.remove(_kAlertsPrefsKey);
        await prefs.remove(_kOfflinePrefsKey);
      } catch (_) {}
    }
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, List<ReceiptEntity>>> getReceipts({
    String? searchQuery,
    String? categorySlug,
  }) async {
    final String q = (searchQuery ?? '').trim().toLowerCase();
    final List<ReceiptEntity> filtered = _receipts.where((ReceiptEntity r) {
      if (categorySlug != null &&
          categorySlug.isNotEmpty &&
          r.categorySlug != categorySlug) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      final bool matchesMerchant = r.merchantName.toLowerCase().contains(q);
      final bool matchesItem = r.items.any(
        (ReceiptLineItem item) => item.rawName.toLowerCase().contains(q),
      );
      return matchesMerchant || matchesItem;
    }).toList()
      ..sort(
        (ReceiptEntity a, ReceiptEntity b) =>
            b.purchaseDate.compareTo(a.purchaseDate),
      );
    return Right<Failure, List<ReceiptEntity>>(filtered);
  }

  @override
  Future<Either<Failure, ReceiptEntity>> getReceiptById(String id) async {
    for (final ReceiptEntity r in _receipts) {
      if (r.id == id) {
        return Right<Failure, ReceiptEntity>(r);
      }
    }
    return const Left<Failure, ReceiptEntity>(
      NotFoundFailure(
        'No se encontró el ticket solicitado.',
        code: AppErrorCode.receiptNotFound,
      ),
    );
  }

  @override
  Future<Either<Failure, ReceiptEntity>> extractReceiptWithAi({
    required String presetType,
    required bool isOfflineSimulated,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
    String? geminiApiKeyOverride,
    String? localImagePath,
  }) async {
    if (isOfflineSimulated) {
      return const Left<Failure, ReceiptEntity>(
        NetworkFailure(
          'Necesitas conexión a internet para procesar el ticket con IA.',
          AppErrorCode.scanOffline,
        ),
      );
    }

    if (!useSeedData) {
      final DateTime now = DateTime.now();
      return Right<Failure, ReceiptEntity>(
        ReceiptEntity(
          id: 'rcp-scan-${now.millisecondsSinceEpoch}',
          merchantName: 'Nuevo Ticket',
          categorySlug: 'shopping',
          categoryName: 'Compras y Hogar',
          purchaseDate: DateTime(now.year, now.month, now.day),
          totalCents: 0,
          currency: 'EUR',
          isDeductible: false,
          imageLocalPath: localImagePath,
          taxBreakdown: const <TaxBreakdownLine>[],
          items: <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-${now.microsecondsSinceEpoch}',
              lineIndex: 1,
              rawName: 'Producto',
              normalizedName: 'producto',
              quantity: 1,
              unitPriceCents: 0,
              weightKg: 0.0,
              pricePerKgCents: 0,
              totalPriceCents: 0,
            ),
          ],
        ),
      );
    }

    final ReceiptEntity draft = ReceiptEntity(
      id: 'rcp-scan-${DateTime.now().millisecondsSinceEpoch}',
      merchantName: presetType == 'fuel'
          ? 'Estación de Servicio'
          : 'Comercio General',
      categorySlug: presetType == 'fuel' ? 'fuel' : 'shopping',
      categoryName:
          presetType == 'fuel' ? 'Gasolinera y Transporte' : 'Compras y Hogar',
      purchaseDate: DateTime(2026, 3, 18),
      totalCents: 385,
      currency: 'EUR',
      isDeductible: true,
      imageLocalPath: localImagePath,
      taxBreakdown: const <TaxBreakdownLine>[
        TaxBreakdownLine(
          ratePercent: 21,
          netCents: 318,
          vatCents: 67,
          grossCents: 385,
        ),
      ],
      items: const <ReceiptLineItem>[
        ReceiptLineItem(
          id: 'draft-1',
          lineIndex: 1,
          rawName: 'Decoración',
          normalizedName: 'Decoración',
          quantity: 1,
          unitPriceCents: 350,
          weightKg: 0.0,
          pricePerKgCents: 0,
          totalPriceCents: 350,
        ),
        ReceiptLineItem(
          id: 'draft-2',
          lineIndex: 2,
          rawName: '611 Tueten',
          normalizedName: '611 Tueten',
          quantity: 1,
          unitPriceCents: 35,
          weightKg: 0.0,
          pricePerKgCents: 0,
          totalPriceCents: 35,
        ),
      ],
    );
    return Right<Failure, ReceiptEntity>(draft);
  }

  @override
  Future<Either<Failure, ReceiptEntity>> saveVerifiedReceipt(
    ReceiptEntity draft,
  ) async {
    if (draft.merchantName.trim().isEmpty) {
      return const Left<Failure, ReceiptEntity>(
        ValidationFailure(
          'El nombre del comercio es obligatorio.',
          code: AppErrorCode.merchantRequired,
        ),
      );
    }
    if (draft.items.isEmpty) {
      return const Left<Failure, ReceiptEntity>(
        ValidationFailure(
          'El ticket debe incluir al menos un producto.',
          code: AppErrorCode.itemsRequired,
        ),
      );
    }
    final int recalculatedTotal = draft.items.fold<int>(
      0,
      (int sum, ReceiptLineItem item) => sum + item.totalPriceCents,
    );
    final int finalTotal = recalculatedTotal < 0 ? 0 : recalculatedTotal;
    final String? trimmedSeries = draft.recurringSeriesId?.trim();
    final String? resolvedSeriesId = draft.isRecurring
        ? ((trimmedSeries != null && trimmedSeries.isNotEmpty)
            ? trimmedSeries
            : _nextUniqueSeriesId(DateTime.now()))
        : trimmedSeries;
    final int? resolvedRecurringDay = draft.isRecurring
        ? (draft.recurringDay ?? draft.purchaseDate.day).clamp(1, 31)
        : draft.recurringDay;
    final ReceiptEntity saved = draft.copyWith(
      merchantName: draft.merchantName.trim(),
      totalCents: finalTotal,
      recurringSeriesId: resolvedSeriesId,
      recurringDay: resolvedRecurringDay,
    );
    final int existingIdx = _receipts.indexWhere(
      (ReceiptEntity r) => r.id == saved.id,
    );
    if (existingIdx >= 0) {
      _receipts[existingIdx] = saved;
    } else {
      _receipts.insert(0, saved);
    }
    await _persistToDisk();
    return Right<Failure, ReceiptEntity>(saved);
  }

  /// Replaces a local temporary receipt ID with the cloud UUID returned by Supabase
  /// without duplicating the receipt in local cache.
  Future<void> replaceReceiptId(String oldId, String newId) async {
    if (oldId == newId || newId.isEmpty) return;
    final int idx = _receipts.indexWhere((ReceiptEntity r) => r.id == oldId);
    if (idx < 0) return;
    final ReceiptEntity existing = _receipts[idx];
    final ReceiptEntity replaced = existing.copyWith(id: newId);
    _receipts.removeWhere((ReceiptEntity r) => r.id == newId);
    final int replaceIdx = _receipts.indexWhere(
      (ReceiptEntity r) => r.id == oldId,
    );
    if (replaceIdx >= 0) {
      _receipts[replaceIdx] = replaced;
    } else {
      _receipts.insert(0, replaced);
    }
    await _persistToDisk();
  }

  @override
  Future<Either<Failure, void>> deleteReceipt(String id) async {
    _receipts.removeWhere((ReceiptEntity r) => r.id == id);
    await _persistToDisk();
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, AnalyticsSummary>> getAnalyticsSummary(
    AnalyticsPeriod period, {
    DateTime? referenceDate,
  }) async {
    final DateTime now = DateTime.now();

    // 1. Collect all available months with tickets for navigation
    final Set<String> monthKeySet = <String>{};
    final List<DateTime> availableMonths = <DateTime>[];
    for (final ReceiptEntity r in _receipts) {
      final String mKey = '${r.purchaseDate.year}-${r.purchaseDate.month}';
      if (monthKeySet.add(mKey)) {
        availableMonths.add(DateTime(r.purchaseDate.year, r.purchaseDate.month));
      }
    }
    availableMonths.sort((DateTime a, DateTime b) => b.compareTo(a));

    // 2. Determine target date
    DateTime target = referenceDate ?? DateTime(now.year, now.month);
    if (referenceDate == null && period == AnalyticsPeriod.month && _receipts.isNotEmpty) {
      final bool hasThisMonth = _receipts.any(
        (ReceiptEntity r) =>
            r.purchaseDate.year == now.year && r.purchaseDate.month == now.month,
      );
      if (!hasThisMonth && availableMonths.isNotEmpty) {
        // Smart fallback: default to the latest active month that contains receipts
        target = availableMonths.first;
      }
    }

    // 3. Filter receipts for the selected period
    final List<ReceiptEntity> periodReceipts = _receipts.where((ReceiptEntity r) {
      if (useSeedData) return true;
      return switch (period) {
        AnalyticsPeriod.month =>
          r.purchaseDate.year == target.year && r.purchaseDate.month == target.month,
        AnalyticsPeriod.year => r.purchaseDate.year == target.year,
        AnalyticsPeriod.all => true,
      };
    }).toList();

    final List<ReceiptEntity> source = periodReceipts;

    if (source.isEmpty) {
      return Right<Failure, AnalyticsSummary>(
        AnalyticsSummary(
          period: period,
          ticketCount: 0,
          totalSpentCents: 0,
          averageTicketCents: 0,
          mostVisitedStoreName: '-',
          mostVisitedStoreCount: 0,
          mostExpensiveStoreName: '-',
          mostExpensiveStoreCents: 0,
          monthlySeries: const <MonthlySpendPoint>[],
          categorySeries: const <CategorySpendPoint>[],
          referenceDate: target,
          availableMonths: availableMonths,
        ),
      );
    }

    final int count = source.length;
    final int total = source.fold<int>(
      0,
      (int acc, ReceiptEntity r) => acc + r.totalCents,
    );
    final int avg = count > 0 ? (total / count).round() : 0;

    final Map<String, int> storeCounts = <String, int>{};
    final Map<String, int> storeTotals = <String, int>{};
    final Map<String, String> storeDisplayNames = <String, String>{};
    final Map<int, int> monthTotalsByYm = <int, int>{};
    final Map<int, String> monthLabelsByYm = <int, String>{};
    final Map<String, int> categoryTotals = <String, int>{};

    const List<String> monthNames = <String>[
      'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
    ];

    for (final ReceiptEntity r in source) {
      final String trimmedStore = r.merchantName.trim();
      final String storeKey = trimmedStore.toLowerCase();
      storeDisplayNames.putIfAbsent(storeKey, () => trimmedStore);
      storeCounts[storeKey] = (storeCounts[storeKey] ?? 0) + 1;
      storeTotals[storeKey] = (storeTotals[storeKey] ?? 0) + r.totalCents;

      final int ymKey = r.purchaseDate.year * 100 + r.purchaseDate.month;
      final String mLabel =
          '${monthNames[r.purchaseDate.month - 1]} ${r.purchaseDate.year.toString().substring(2)}';
      monthLabelsByYm[ymKey] = mLabel;
      monthTotalsByYm[ymKey] = (monthTotalsByYm[ymKey] ?? 0) + r.totalCents;

      categoryTotals[r.categorySlug] =
          (categoryTotals[r.categorySlug] ?? 0) + r.totalCents;
    }

    final MapEntry<String, int> topVisit = storeCounts.entries.reduce(
      (MapEntry<String, int> a, MapEntry<String, int> b) =>
          a.value >= b.value ? a : b,
    );
    final MapEntry<String, int> topSpend = storeTotals.entries.reduce(
      (MapEntry<String, int> a, MapEntry<String, int> b) =>
          a.value >= b.value ? a : b,
    );

    final List<int> sortedYmKeys = monthTotalsByYm.keys.toList()..sort();
    final List<MonthlySpendPoint> monthly = sortedYmKeys
        .map(
          (int ym) => MonthlySpendPoint(
            label: monthLabelsByYm[ym]!,
            totalCents: monthTotalsByYm[ym]!,
          ),
        )
        .toList();

    final List<CategorySpendPoint> byCategory = categoryTotals.entries
        .map(
          (MapEntry<String, int> e) => CategorySpendPoint(
            categorySlug: e.key,
            categoryName: categoryLabelForSlug(e.key),
            totalCents: e.value,
            shareRatio: total > 0 ? e.value / total : 0.0,
          ),
        )
        .toList()
      ..sort(
        (CategorySpendPoint a, CategorySpendPoint b) =>
            b.totalCents.compareTo(a.totalCents),
      );

    return Right<Failure, AnalyticsSummary>(
      AnalyticsSummary(
        period: period,
        ticketCount: count,
        totalSpentCents: total,
        averageTicketCents: avg,
        mostVisitedStoreName: storeDisplayNames[topVisit.key] ?? topVisit.key,
        mostVisitedStoreCount: topVisit.value,
        mostExpensiveStoreName: storeDisplayNames[topSpend.key] ?? topSpend.key,
        mostExpensiveStoreCents: topSpend.value,
        monthlySeries: monthly,
        categorySeries: byCategory,
        referenceDate: target,
        availableMonths: availableMonths,
      ),
    );
  }

  @override
  Future<Either<Failure, ProductPriceHistory>> getProductPriceHistory(
    String normalizedName,
  ) async {
    final String key = normalizeProductName(normalizedName);
    final List<StorePriceComparison> points = <StorePriceComparison>[];

    for (final ReceiptEntity r in _receipts) {
      for (final ReceiptLineItem item in r.items) {
        if (normalizeProductName(item.normalizedName) == key ||
            normalizeProductName(item.rawName) == key) {
          final int refPrice = (item.weightKg > 0 && item.unitPriceCents == 0)
              ? (item.pricePerKgCents > 0
                    ? item.pricePerKgCents
                    : item.totalPriceCents)
              : item.unitPriceCents;
          points.add(
            StorePriceComparison(
              storeName: r.merchantName,
              unitPriceCents: refPrice,
              purchaseDate: r.purchaseDate,
            ),
          );
        }
      }
    }

    if (points.isEmpty) {
      return Right<Failure, ProductPriceHistory>(
        ProductPriceHistory(
          normalizedName: key,
          canonicalTitle: key.toUpperCase(),
          lowestPriceCents: 0,
          highestPriceCents: 0,
          lastPriceCents: 0,
          alertEnabled: _priceAlerts[key] ?? false,
          observations: const <StorePriceComparison>[],
        ),
      );
    }

    points.sort(
      (StorePriceComparison a, StorePriceComparison b) =>
          b.purchaseDate.compareTo(a.purchaseDate),
    );

    final List<int> prices = points
        .map((StorePriceComparison p) => p.unitPriceCents)
        .toList();
    prices.sort();

    return Right<Failure, ProductPriceHistory>(
      ProductPriceHistory(
        normalizedName: key,
        canonicalTitle: key.toUpperCase(),
        lowestPriceCents: prices.first,
        highestPriceCents: prices.last,
        lastPriceCents: points.first.unitPriceCents,
        alertEnabled: _priceAlerts[key] ?? false,
        observations: points,
      ),
    );
  }

  @override
  Future<Either<Failure, ProductPriceHistory>> togglePriceAlert(
    String normalizedName,
  ) async {
    final String key = normalizeProductName(normalizedName);
    final bool current = _priceAlerts[key] ?? false;
    _priceAlerts[key] = !current;
    await _persistToDisk();
    return getProductPriceHistory(key);
  }

  @override
  Future<Either<Failure, List<BudgetEntity>>> getBudgets() async {
    final DateTime now = DateTime.now();
    int targetYear = now.year;
    int targetMonth = now.month;

    if (useSeedData && _receipts.isNotEmpty) {
      final bool hasThisMonth = _receipts.any(
        (ReceiptEntity r) =>
            r.purchaseDate.year == now.year &&
            r.purchaseDate.month == now.month,
      );
      if (!hasThisMonth) {
        final List<DateTime> months = _receipts
            .map(
              (ReceiptEntity r) =>
                  DateTime(r.purchaseDate.year, r.purchaseDate.month),
            )
            .toList()
          ..sort((DateTime a, DateTime b) => b.compareTo(a));
        targetYear = months.first.year;
        targetMonth = months.first.month;
      }
    }

    final List<ReceiptEntity> monthlyReceipts = _receipts
        .where(
          (ReceiptEntity r) =>
              r.purchaseDate.year == targetYear &&
              r.purchaseDate.month == targetMonth,
        )
        .toList();

    final int totalSpent = monthlyReceipts.fold<int>(
      0,
      (int s, ReceiptEntity r) => s + r.totalCents,
    );
    int spentForSlug(String slug) => monthlyReceipts
        .where(
          (ReceiptEntity r) => canonicalCategorySlug(r.categorySlug) == slug,
        )
        .fold<int>(0, (int s, ReceiptEntity r) => s + r.totalCents);

    int thresholdFor(String slug) => _budgetThresholds[slug] ?? 80;

    return Right<Failure, List<BudgetEntity>>(<BudgetEntity>[
      BudgetEntity(
        id: 'bdg-global',
        categorySlug: 'global',
        categoryLabel: 'Presupuesto Mensual Global',
        monthlyLimitCents: _budgetLimitsCents['global'] ?? 45000,
        currentSpentCents: totalSpent,
        alertThresholdPercent: thresholdFor('global'),
      ),
      BudgetEntity(
        id: 'bdg-super',
        categorySlug: 'supermarket',
        categoryLabel: 'Supermercado',
        monthlyLimitCents: _budgetLimitsCents['supermarket'] ?? 26000,
        currentSpentCents: spentForSlug('supermarket'),
        alertThresholdPercent: thresholdFor('supermarket'),
      ),
      BudgetEntity(
        id: 'bdg-rest',
        categorySlug: 'restaurant',
        categoryLabel: 'Restaurantes y Cafés',
        monthlyLimitCents: _budgetLimitsCents['restaurant'] ?? 11000,
        currentSpentCents: spentForSlug('restaurant'),
        alertThresholdPercent: thresholdFor('restaurant'),
      ),
      BudgetEntity(
        id: 'bdg-shop',
        categorySlug: 'shopping',
        categoryLabel: 'Compras y Hogar',
        monthlyLimitCents: _budgetLimitsCents['shopping'] ?? 8000,
        currentSpentCents: spentForSlug('shopping'),
        alertThresholdPercent: thresholdFor('shopping'),
      ),
      BudgetEntity(
        id: 'bdg-fuel',
        categorySlug: 'fuel',
        categoryLabel: 'Gasolinera y Transporte',
        monthlyLimitCents: _budgetLimitsCents['fuel'] ?? 10000,
        currentSpentCents: spentForSlug('fuel'),
        alertThresholdPercent: thresholdFor('fuel'),
      ),
      BudgetEntity(
        id: 'bdg-services',
        categorySlug: 'services',
        categoryLabel: 'Servicios y Facturas',
        monthlyLimitCents: _budgetLimitsCents['services'] ?? 12000,
        currentSpentCents: spentForSlug('services'),
        alertThresholdPercent: thresholdFor('services'),
      ),
      BudgetEntity(
        id: 'bdg-health',
        categorySlug: 'health',
        categoryLabel: 'Salud y Farmacia',
        monthlyLimitCents: _budgetLimitsCents['health'] ?? 15000,
        currentSpentCents: spentForSlug('health'),
        alertThresholdPercent: thresholdFor('health'),
      ),
      BudgetEntity(
        id: 'bdg-other',
        categorySlug: 'other',
        categoryLabel: 'Otros Gastos',
        monthlyLimitCents: _budgetLimitsCents['other'] ?? 10000,
        currentSpentCents: spentForSlug('other'),
        alertThresholdPercent: thresholdFor('other'),
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<BudgetEntity>>> upsertBudget({
    required String categorySlug,
    required int monthlyLimitCents,
    required int alertThresholdPercent,
  }) async {
    if (monthlyLimitCents <= 0) {
      return const Left<Failure, List<BudgetEntity>>(
        ValidationFailure(
          'El límite mensual debe ser mayor que 0 €.',
          code: AppErrorCode.budgetLimitInvalid,
        ),
      );
    }
    _budgetLimitsCents[categorySlug] = monthlyLimitCents;
    _budgetThresholds[categorySlug] = alertThresholdPercent.clamp(1, 100);
    await _persistToDisk();
    return getBudgets();
  }

  String _escapeCsvField(String v) {
    String sanitized = v.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    if (sanitized.isNotEmpty &&
        const <String>['=', '+', '-', '@'].contains(sanitized[0])) {
      sanitized = "'$sanitized";
    }
    final String escaped = sanitized.replaceAll('"', '""');
    return '"$escaped"';
  }

  @override
  Future<Either<Failure, String>> exportReceiptsCsv({
    String? categorySlug,
    bool deductibleOnly = false,
  }) async {
    final StringBuffer buffer = StringBuffer(
      '\uFEFFFecha,Comercio,Categoria,Divisa,Deducible,Base_EUR,IVA_EUR,Total_EUR\n',
    );
    for (final ReceiptEntity r in _receipts) {
      if (categorySlug != null && r.categorySlug != categorySlug) {
        continue;
      }
      if (deductibleOnly && !r.isDeductible) {
        continue;
      }
      final int vatCents = r.taxBreakdown.fold<int>(
        0,
        (int sum, TaxBreakdownLine t) => sum + t.vatCents,
      );
      final int maxNet = r.totalCents > 0 ? r.totalCents : 0;
      final int netCents = (r.totalCents - vatCents).clamp(0, maxNet);
      buffer.writeln(
        '${r.slashDate},${_escapeCsvField(r.merchantName)},'
        '${_escapeCsvField(r.categoryName)},'
        '${_escapeCsvField(r.currency)},'
        '${r.isDeductible ? "SI" : "NO"},'
        '${(netCents / 100).toStringAsFixed(2)},'
        '${(vatCents / 100).toStringAsFixed(2)},'
        '${(r.totalCents / 100).toStringAsFixed(2)}',
      );
    }
    return Right<Failure, String>(buffer.toString());
  }

  String _nextUniqueSeriesId(DateTime refNow) {
    final String base = 'rec-${refNow.millisecondsSinceEpoch}';
    final bool exists = _receipts.any(
      (ReceiptEntity r) => r.recurringSeriesId == base,
    );
    if (!exists) return base;
    _recurringSeriesSeq += 1;
    return '$base-$_recurringSeriesSeq';
  }

  String? _resolveReceiptSeriesId(ReceiptEntity receipt) {
    final String trimmed = (receipt.recurringSeriesId ?? '').trim();
    if (trimmed.isNotEmpty) return trimmed;
    return receipt.isRecurring ? receipt.id : null;
  }

  @override
  Future<Either<Failure, List<ReceiptEntity>>> materializeRecurringReceipts({
    DateTime? now,
  }) async {
    try {
      final List<ReceiptEntity> generated = _materializer(
        receipts: List<ReceiptEntity>.unmodifiable(_receipts),
        now: now,
      );
      if (generated.isEmpty) {
        return const Right<Failure, List<ReceiptEntity>>(<ReceiptEntity>[]);
      }

      final List<ReceiptEntity> inserted = <ReceiptEntity>[];
      for (final ReceiptEntity r in generated) {
        final bool alreadyExists = _receipts.any(
          (ReceiptEntity existing) =>
              existing.id == r.id ||
              (r.recurringSeriesId != null &&
                  _resolveReceiptSeriesId(existing) == r.recurringSeriesId &&
                  existing.purchaseDate.year == r.purchaseDate.year &&
                  existing.purchaseDate.month == r.purchaseDate.month),
        );
        if (!alreadyExists) {
          _receipts.add(r);
          inserted.add(r);
        }
      }

      if (inserted.isNotEmpty) {
        _receipts.sort(
          (ReceiptEntity a, ReceiptEntity b) =>
              b.purchaseDate.compareTo(a.purchaseDate),
        );
        await _persistToDisk();
      }
      return Right<Failure, List<ReceiptEntity>>(inserted);
    } catch (e) {
      return Left<Failure, List<ReceiptEntity>>(
        ServerFailure(e.toString(), AppErrorCode.unknown),
      );
    }
  }

  /// Updates the active flag of all local receipts belonging to [seriesId]
  /// without triggering materialization (used by [SupabaseRestTicketRepository]
  /// so cloud sync + materialization happen in a single coordinated step).
  Future<Either<Failure, void>> updateRecurringSeriesActiveLocalOnly({
    required String seriesId,
    required bool isActive,
  }) async {
    final String cleanSeriesId = seriesId.trim();
    if (cleanSeriesId.isEmpty) {
      return const Left<Failure, void>(
        NotFoundFailure(
          'No se encontró la serie recurrente.',
          code: AppErrorCode.receiptNotFound,
        ),
      );
    }

    bool matched = false;
    for (int i = 0; i < _receipts.length; i++) {
      final ReceiptEntity r = _receipts[i];
      if (_resolveReceiptSeriesId(r) == cleanSeriesId) {
        matched = true;
        _receipts[i] = r.copyWith(
          isRecurring: true,
          recurringSeriesId: cleanSeriesId,
          recurringDay: (r.recurringDay ?? r.purchaseDate.day).clamp(1, 31),
          isRecurringActive: isActive,
        );
      }
    }

    if (!matched) {
      return const Left<Failure, void>(
        NotFoundFailure(
          'No se encontró la serie recurrente.',
          code: AppErrorCode.receiptNotFound,
        ),
      );
    }

    await _persistToDisk();
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> setRecurringSeriesActive({
    required String seriesId,
    required bool isActive,
  }) async {
    final Either<Failure, void> updated =
        await updateRecurringSeriesActiveLocalOnly(
          seriesId: seriesId,
          isActive: isActive,
        );
    if (updated.isLeft()) {
      return updated;
    }
    if (isActive) {
      await materializeRecurringReceipts();
    }
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, ReceiptEntity>> upsertRecurringExpense({
    String? seriesId,
    required String merchantName,
    required String categorySlug,
    required int amountCents,
    required int dayOfMonth,
    required bool isDeductible,
    DateTime? referenceNow,
  }) async {
    final String cleanMerchant = merchantName.trim();
    if (cleanMerchant.isEmpty) {
      return const Left<Failure, ReceiptEntity>(
        ValidationFailure(
          'El nombre del comercio es obligatorio.',
          code: AppErrorCode.merchantRequired,
        ),
      );
    }
    if (amountCents <= 0) {
      return const Left<Failure, ReceiptEntity>(
        ValidationFailure(
          'El importe mensual debe ser mayor que 0 €.',
          code: AppErrorCode.budgetLimitInvalid,
        ),
      );
    }

    final int clampedDay = dayOfMonth.clamp(1, 31);
    final DateTime refNow = referenceNow ?? DateTime.now();
    final int lastDayOfMonth = DateTime(refNow.year, refNow.month + 1, 0).day;
    final int safeDay = clampedDay > lastDayOfMonth ? lastDayOfMonth : clampedDay;
    final DateTime targetDate = DateTime(refNow.year, refNow.month, safeDay);

    final String slug = canonicalCategorySlug(categorySlug);
    final String categoryName = categoryLabelForSlug(slug);
    final String currency =
        _user.defaultCurrency.isNotEmpty ? _user.defaultCurrency : 'EUR';
    final String cleanSeriesId = (seriesId ?? '').trim();

    if (cleanSeriesId.isEmpty) {
      final String newSeriesId = _nextUniqueSeriesId(refNow);
      final String monthStr = refNow.month.toString().padLeft(2, '0');
      final String receiptId = 'rcp-rec-$newSeriesId-${refNow.year}-$monthStr';
      final ReceiptEntity created = ReceiptEntity(
        id: receiptId,
        merchantName: cleanMerchant,
        categorySlug: slug,
        categoryName: categoryName,
        purchaseDate: targetDate,
        totalCents: amountCents,
        currency: currency,
        isDeductible: isDeductible,
        isRecurring: true,
        recurringSeriesId: newSeriesId,
        recurringDay: clampedDay,
        isRecurringActive: true,
        taxBreakdown: const <TaxBreakdownLine>[],
        items: <ReceiptLineItem>[
          ReceiptLineItem(
            id: '$receiptId-itm-1',
            lineIndex: 1,
            rawName: cleanMerchant,
            normalizedName: normalizeProductName(cleanMerchant),
            quantity: 1,
            unitPriceCents: amountCents,
            weightKg: 0,
            pricePerKgCents: 0,
            totalPriceCents: amountCents,
          ),
        ],
      );
      return saveVerifiedReceipt(created);
    }

    ReceiptEntity? currentMonthReceipt;
    for (final ReceiptEntity r in _receipts) {
      if (_resolveReceiptSeriesId(r) == cleanSeriesId &&
          r.purchaseDate.year == refNow.year &&
          r.purchaseDate.month == refNow.month) {
        currentMonthReceipt = r;
        break;
      }
    }

    if (currentMonthReceipt != null) {
      final String itemId = currentMonthReceipt.items.isNotEmpty
          ? currentMonthReceipt.items.first.id
          : '${currentMonthReceipt.id}-itm-1';
      final ReceiptEntity updated = currentMonthReceipt.copyWith(
        merchantName: cleanMerchant,
        categorySlug: slug,
        categoryName: categoryName,
        purchaseDate: targetDate,
        totalCents: amountCents,
        isDeductible: isDeductible,
        isRecurring: true,
        recurringSeriesId: cleanSeriesId,
        recurringDay: clampedDay,
        isRecurringActive: true,
        items: <ReceiptLineItem>[
          ReceiptLineItem(
            id: itemId,
            lineIndex: 1,
            rawName: cleanMerchant,
            normalizedName: normalizeProductName(cleanMerchant),
            quantity: 1,
            unitPriceCents: amountCents,
            weightKg: 0,
            pricePerKgCents: 0,
            totalPriceCents: amountCents,
          ),
        ],
      );
      return saveVerifiedReceipt(updated);
    }

    final String monthStr = refNow.month.toString().padLeft(2, '0');
    final String receiptId = 'rcp-rec-$cleanSeriesId-${refNow.year}-$monthStr';
    final ReceiptEntity nextOccurrence = ReceiptEntity(
      id: receiptId,
      merchantName: cleanMerchant,
      categorySlug: slug,
      categoryName: categoryName,
      purchaseDate: targetDate,
      totalCents: amountCents,
      currency: currency,
      isDeductible: isDeductible,
      isRecurring: true,
      recurringSeriesId: cleanSeriesId,
      recurringDay: clampedDay,
      isRecurringActive: true,
      taxBreakdown: const <TaxBreakdownLine>[],
      items: <ReceiptLineItem>[
        ReceiptLineItem(
          id: '$receiptId-itm-1',
          lineIndex: 1,
          rawName: cleanMerchant,
          normalizedName: normalizeProductName(cleanMerchant),
          quantity: 1,
          unitPriceCents: amountCents,
          weightKg: 0,
          pricePerKgCents: 0,
          totalPriceCents: amountCents,
        ),
      ],
    );
    return saveVerifiedReceipt(nextOccurrence);
  }
}
