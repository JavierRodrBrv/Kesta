import 'dart:convert';
import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/ticket_entities.dart';
import '../../domain/repositories/ticket_repository.dart';

/// Persistent local repository backed by `SharedPreferences` on disk, with optional
/// in-memory seed mode for deterministic tests (`useSeedData: true` by default in unit tests,
/// `useSeedData: false` in real app execution so the user starts with 0 hardcoded tickets).
final class LocalMemoryTicketRepository implements TicketRepository {
  LocalMemoryTicketRepository({this.useSeedData = true}) {
    _user = UserProfile(
      id: useSeedData ? 'usr-01' : '',
      email: useSeedData ? 'alex.rivera@ejemplo.es' : '',
      displayName: useSeedData ? 'Alex Rivera' : 'Mi Cuenta',
      preferredLocale: 'es',
      defaultCurrency: 'EUR',
      planTier: 'free',
    );
    if (useSeedData) {
      _populateDemoData();
    }
  }

  final bool useSeedData;
  static const String _kReceiptsPrefsKey = 'kesta_local_receipts_v1';
  static const String _kUserPrefsKey = 'kesta_local_user_v1';
  static const String _kBudgetsPrefsKey = 'kesta_local_budgets_v1';
  static const String _kAlertsPrefsKey = 'kesta_local_alerts_v1';
  static const String _kOfflinePrefsKey = 'kesta_local_offline_v1';

  late UserProfile _user;
  bool _isOfflineSimulated = false;

  @override
  bool get isOfflineSimulated => _isOfflineSimulated;

  @override
  Future<void> setOfflineMode(bool isOffline) async {
    _isOfflineSimulated = isOffline;
    await _persistToDisk();
  }
  final List<ReceiptEntity> _receipts = <ReceiptEntity>[];
  final Map<String, bool> _priceAlerts = <String, bool>{
    'ac. oliva suave 1l': true,
    'aguacate pieza': false,
    'Decoración': false,
  };
  final Map<String, int> _budgetLimitsCents = <String, int>{
    'global': 45000, // 450,00 €
    'supermarket': 26000, // 260,00 €
    'shopping': 8000, // 80,00 €
    'restaurant': 11000, // 110,00 €
  };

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
      final String? rawAlerts = prefs.getString(_kAlertsPrefsKey);
      if (rawAlerts != null && rawAlerts.isNotEmpty) {
        final Map<String, dynamic> map =
            jsonDecode(rawAlerts) as Map<String, dynamic>;
        map.forEach((String k, dynamic v) {
          if (v is bool) _priceAlerts[k] = v;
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
  }) async {
    if (email.trim().isEmpty && provider == 'email') {
      return const Left<Failure, UserProfile>(
        ValidationFailure('Introduce un correo electrónico válido.'),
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
  Future<Either<Failure, void>> signOut() async {
    if (!useSeedData) {
      _receipts.clear();
      _user = const UserProfile(
        id: '',
        email: '',
        displayName: '',
        preferredLocale: 'es',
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
    _receipts.clear();
    if (!useSeedData) {
      try {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.remove(_kReceiptsPrefsKey);
        await prefs.remove(_kUserPrefsKey);
        await prefs.remove(_kBudgetsPrefsKey);
        await prefs.remove(_kAlertsPrefsKey);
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
      NotFoundFailure('No se encontró el ticket solicitado.'),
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
      return const Left<Failure, ReceiptEntity>(NetworkFailure());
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
    if (draft.items.isEmpty) {
      return const Left<Failure, ReceiptEntity>(
        ValidationFailure('El ticket debe incluir al menos un producto.'),
      );
    }
    final int recalculatedTotal = draft.items.fold<int>(
      0,
      (int sum, ReceiptLineItem item) => sum + item.totalPriceCents,
    );
    final int finalTotal =
        recalculatedTotal != 0 ? recalculatedTotal : draft.totalCents;
    final ReceiptEntity saved = draft.copyWith(
      totalCents: finalTotal,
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
    final Map<String, int> monthTotals = <String, int>{};
    final Map<String, int> categoryTotals = <String, int>{};

    const List<String> monthNames = <String>[
      'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'
    ];

    for (final ReceiptEntity r in source) {
      storeCounts[r.merchantName] = (storeCounts[r.merchantName] ?? 0) + 1;
      storeTotals[r.merchantName] =
          (storeTotals[r.merchantName] ?? 0) + r.totalCents;
      final String mLabel =
          '${monthNames[r.purchaseDate.month - 1]} ${r.purchaseDate.year.toString().substring(2)}';
      monthTotals[mLabel] = (monthTotals[mLabel] ?? 0) + r.totalCents;
      categoryTotals[r.categoryName] =
          (categoryTotals[r.categoryName] ?? 0) + r.totalCents;
    }

    final MapEntry<String, int> topVisit = storeCounts.entries.reduce(
      (MapEntry<String, int> a, MapEntry<String, int> b) =>
          a.value >= b.value ? a : b,
    );
    final MapEntry<String, int> topSpend = storeTotals.entries.reduce(
      (MapEntry<String, int> a, MapEntry<String, int> b) =>
          a.value >= b.value ? a : b,
    );

    final List<MonthlySpendPoint> monthly = monthTotals.entries
        .map(
          (MapEntry<String, int> e) =>
              MonthlySpendPoint(label: e.key, totalCents: e.value),
        )
        .toList();

    final List<CategorySpendPoint> byCategory = categoryTotals.entries
        .map(
          (MapEntry<String, int> e) => CategorySpendPoint(
            categoryName: e.key,
            totalCents: e.value,
            shareRatio: total > 0 ? e.value / total : 0.0,
          ),
        )
        .toList();

    return Right<Failure, AnalyticsSummary>(
      AnalyticsSummary(
        period: period,
        ticketCount: count,
        totalSpentCents: total,
        averageTicketCents: avg,
        mostVisitedStoreName: topVisit.key,
        mostVisitedStoreCount: topVisit.value,
        mostExpensiveStoreName: topSpend.key,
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
    final String key = normalizedName.trim();
    final List<StorePriceComparison> points = <StorePriceComparison>[];

    for (final ReceiptEntity r in _receipts) {
      for (final ReceiptLineItem item in r.items) {
        if (item.normalizedName.toLowerCase() == key.toLowerCase() ||
            item.rawName.toLowerCase() == key.toLowerCase()) {
          points.add(
            StorePriceComparison(
              storeName: r.merchantName,
              unitPriceCents: item.unitPriceCents,
              purchaseDate: r.purchaseDate,
            ),
          );
        }
      }
    }

    if (points.isEmpty) {
      points.add(
        StorePriceComparison(
          storeName: 'Sin compras previas',
          unitPriceCents: 0,
          purchaseDate: DateTime.now(),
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
    final bool current = _priceAlerts[normalizedName] ?? false;
    _priceAlerts[normalizedName] = !current;
    await _persistToDisk();
    return getProductPriceHistory(normalizedName);
  }

  @override
  Future<Either<Failure, List<BudgetEntity>>> getBudgets() async {
    final int totalSpent = _receipts.fold<int>(
      0,
      (int s, ReceiptEntity r) => s + r.totalCents,
    );
    int spentForSlug(String slug) => _receipts
        .where((ReceiptEntity r) => r.categorySlug == slug)
        .fold<int>(0, (int s, ReceiptEntity r) => s + r.totalCents);

    return Right<Failure, List<BudgetEntity>>(<BudgetEntity>[
      BudgetEntity(
        id: 'bdg-global',
        categorySlug: 'global',
        categoryLabel: 'Presupuesto Mensual Global',
        monthlyLimitCents: _budgetLimitsCents['global'] ?? 45000,
        currentSpentCents: totalSpent,
        alertThresholdPercent: 80,
      ),
      BudgetEntity(
        id: 'bdg-super',
        categorySlug: 'supermarket',
        categoryLabel: 'Supermercado',
        monthlyLimitCents: _budgetLimitsCents['supermarket'] ?? 26000,
        currentSpentCents: spentForSlug('supermarket'),
        alertThresholdPercent: 80,
      ),
      BudgetEntity(
        id: 'bdg-shop',
        categorySlug: 'shopping',
        categoryLabel: 'Compras y Hogar',
        monthlyLimitCents: _budgetLimitsCents['shopping'] ?? 8000,
        currentSpentCents: spentForSlug('shopping'),
        alertThresholdPercent: 80,
      ),
      BudgetEntity(
        id: 'bdg-rest',
        categorySlug: 'restaurant',
        categoryLabel: 'Restaurantes y Cafés',
        monthlyLimitCents: _budgetLimitsCents['restaurant'] ?? 11000,
        currentSpentCents: spentForSlug('restaurant'),
        alertThresholdPercent: 80,
      ),
      BudgetEntity(
        id: 'bdg-health',
        categorySlug: 'health',
        categoryLabel: 'Salud y Farmacia',
        monthlyLimitCents: _budgetLimitsCents['health'] ?? 15000,
        currentSpentCents: spentForSlug('health'),
        alertThresholdPercent: 80,
      ),
      BudgetEntity(
        id: 'bdg-trans',
        categorySlug: 'transport',
        categoryLabel: 'Transporte y Movilidad',
        monthlyLimitCents: _budgetLimitsCents['transport'] ?? 10000,
        currentSpentCents: spentForSlug('transport'),
        alertThresholdPercent: 80,
      ),
      BudgetEntity(
        id: 'bdg-ent',
        categorySlug: 'entertainment',
        categoryLabel: 'Ocio y Entretenimiento',
        monthlyLimitCents: _budgetLimitsCents['entertainment'] ?? 8000,
        currentSpentCents: spentForSlug('entertainment'),
        alertThresholdPercent: 80,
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
        ValidationFailure('El límite mensual debe ser mayor que 0 €.'),
      );
    }
    _budgetLimitsCents[categorySlug] = monthlyLimitCents;
    await _persistToDisk();
    return getBudgets();
  }

  @override
  Future<Either<Failure, String>> exportReceiptsCsv({
    String? categorySlug,
    bool deductibleOnly = false,
  }) async {
    final StringBuffer buffer = StringBuffer(
      '\uFEFFFecha,Comercio,Categoria,Deducible,Base_EUR,IVA_EUR,Total_EUR\n',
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
      final int netCents = r.totalCents - vatCents;
      buffer.writeln(
        '${r.slashDate},"${r.merchantName}","${r.categoryName}",'
        '${r.isDeductible ? "SI" : "NO"},'
        '${(netCents / 100).toStringAsFixed(2)},'
        '${(vatCents / 100).toStringAsFixed(2)},'
        '${(r.totalCents / 100).toStringAsFixed(2)}',
      );
    }
    return Right<Failure, String>(buffer.toString());
  }
}
