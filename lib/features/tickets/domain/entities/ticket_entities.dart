import 'package:equatable/equatable.dart';

/// Normalizes a raw product name for grouping and price-history comparisons.
String normalizeProductName(String raw) =>
    raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

int _asInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) {
    return num.tryParse(v.trim().replaceAll(',', '.'))?.toInt() ?? fallback;
  }
  return fallback;
}

double _asDouble(dynamic v, [double fallback = 0.0]) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) {
    return num.tryParse(v.trim().replaceAll(',', '.'))?.toDouble() ?? fallback;
  }
  return fallback;
}

/// Formatter helper for integer cents -> localized currency string with thousands separator (e.g. 123456 -> "1.234,56 €").
String formatCents(int cents, {String currency = 'EUR'}) {
  final bool isNegative = cents < 0;
  final int absCents = cents.abs();
  final int whole = absCents ~/ 100;
  final int fraction = absCents % 100;
  final String wholeStr = whole.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (Match _) => '.',
  );
  final String formatted =
      '${isNegative ? "-" : ""}$wholeStr,${fraction.toString().padLeft(2, '0')}';
  final String symbol = switch (currency) {
    'USD' => r'$',
    'GBP' => '£',
    _ => '€',
  };
  return '$formatted $symbol';
}

final class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.preferredLocale,
    required this.defaultCurrency,
    required this.planTier,
    this.themePreference = 'dark',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      displayName: (json['display_name'] ?? json['displayName'] ?? '').toString(),
      preferredLocale: (json['preferred_locale'] ?? json['preferredLocale'] ?? 'es').toString(),
      defaultCurrency: (json['default_currency'] ?? json['defaultCurrency'] ?? 'EUR').toString(),
      planTier: (json['plan_tier'] ?? json['planTier'] ?? 'free').toString(),
      themePreference: (json['theme_preference'] ?? json['themePreference'] ?? 'dark').toString(),
    );
  }

  final String id;
  final String email;
  final String displayName;
  final String preferredLocale; // 'es' | 'en'
  final String defaultCurrency;
  final String planTier; // 'free' | 'pro'
  final String themePreference; // 'dark' | 'light' | 'system'

  String get avatarInitial =>
      displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : 'K';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'email': email,
    'display_name': displayName,
    'preferred_locale': preferredLocale,
    'default_currency': defaultCurrency,
    'plan_tier': planTier,
    'theme_preference': themePreference,
  };

  UserProfile copyWith({
    String? displayName,
    String? preferredLocale,
    String? defaultCurrency,
    String? planTier,
    String? themePreference,
  }) {
    return UserProfile(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      planTier: planTier ?? this.planTier,
      themePreference: themePreference ?? this.themePreference,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    email,
    displayName,
    preferredLocale,
    defaultCurrency,
    planTier,
    themePreference,
  ];
}

final class TaxBreakdownLine extends Equatable {
  const TaxBreakdownLine({
    required this.ratePercent,
    required this.netCents,
    required this.vatCents,
    required this.grossCents,
  });

  factory TaxBreakdownLine.fromJson(Map<String, dynamic> json) {
    return TaxBreakdownLine(
      ratePercent: _asInt(json['rate_percent'] ?? json['ratePercent'], 21),
      netCents: _asInt(json['net_cents'] ?? json['netCents']),
      vatCents: _asInt(json['vat_cents'] ?? json['vatCents']),
      grossCents: _asInt(json['gross_cents'] ?? json['grossCents']),
    );
  }

  final int ratePercent;
  final int netCents;
  final int vatCents;
  final int grossCents;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'rate_percent': ratePercent,
    'net_cents': netCents,
    'vat_cents': vatCents,
    'gross_cents': grossCents,
  };

  @override
  List<Object?> get props => <Object?>[
    ratePercent,
    netCents,
    vatCents,
    grossCents,
  ];
}

final class ReceiptLineItem extends Equatable {
  const ReceiptLineItem({
    required this.id,
    required this.lineIndex,
    required this.rawName,
    required this.normalizedName,
    required this.quantity,
    required this.unitPriceCents,
    required this.weightKg,
    required this.pricePerKgCents,
    required this.totalPriceCents,
  });

  factory ReceiptLineItem.fromJson(Map<String, dynamic> json, {int fallbackIndex = 1}) {
    final String raw = (json['raw_name'] ?? json['rawName'] ?? 'Producto').toString();
    final String norm = (json['normalized_name'] ?? json['normalizedName'] ?? raw).toString();
    final double qty = _asDouble(json['quantity'], 1.0);
    final double weight = _asDouble(json['weight_kg'] ?? json['weightKg']);
    final int totalCents = _asInt(
      json['total_price_cents'] ?? json['totalPriceCents'],
    );
    int unitCents = _asInt(
      json['unit_price_cents'] ?? json['unitPriceCents'],
    );
    int kgCents = _asInt(
      json['price_per_kg_cents'] ?? json['pricePerKgCents'],
    );
    if (weight > 0 && kgCents == 0 && totalCents > 0) {
      kgCents = (totalCents / weight).round();
    } else if (weight <= 0 && unitCents == 0 && totalCents > 0 && qty > 0) {
      unitCents = (totalCents / qty).round();
    }
    return ReceiptLineItem(
      id: (json['id'] ?? 'itm-${DateTime.now().microsecondsSinceEpoch}-$fallbackIndex').toString(),
      lineIndex: _asInt(json['line_index'] ?? json['lineIndex'], fallbackIndex),
      rawName: raw,
      normalizedName: norm,
      quantity: qty,
      unitPriceCents: unitCents,
      weightKg: weight,
      pricePerKgCents: kgCents,
      totalPriceCents: totalCents,
    );
  }

  final String id;
  final int lineIndex;
  final String rawName;
  final String normalizedName;
  final double quantity;
  final int unitPriceCents;
  final double weightKg;
  final int pricePerKgCents;
  final int totalPriceCents;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'line_index': lineIndex,
    'raw_name': rawName,
    'normalized_name': normalizedName,
    'quantity': quantity,
    'unit_price_cents': unitPriceCents,
    'weight_kg': weightKg,
    'price_per_kg_cents': pricePerKgCents,
    'total_price_cents': totalPriceCents,
  };

  ReceiptLineItem copyWith({
    int? lineIndex,
    String? rawName,
    String? normalizedName,
    double? quantity,
    int? unitPriceCents,
    double? weightKg,
    int? pricePerKgCents,
    int? totalPriceCents,
  }) {
    return ReceiptLineItem(
      id: id,
      lineIndex: lineIndex ?? this.lineIndex,
      rawName: rawName ?? this.rawName,
      normalizedName: normalizedName ?? this.normalizedName,
      quantity: quantity ?? this.quantity,
      unitPriceCents: unitPriceCents ?? this.unitPriceCents,
      weightKg: weightKg ?? this.weightKg,
      pricePerKgCents: pricePerKgCents ?? this.pricePerKgCents,
      totalPriceCents: totalPriceCents ?? this.totalPriceCents,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    lineIndex,
    rawName,
    normalizedName,
    quantity,
    unitPriceCents,
    weightKg,
    pricePerKgCents,
    totalPriceCents,
  ];
}

String categoryLabelForSlug(String slug) {
  return switch (slug) {
    'supermarket' => 'Supermercado',
    'restaurant' => 'Restaurantes y Cafés',
    'fuel' => 'Gasolinera y Transporte',
    'shopping' => 'Compras y Hogar',
    'health' => 'Salud y Farmacia',
    'services' => 'Servicios y Facturas',
    'other' => 'Otros Gastos',
    _ => 'Otros Gastos',
  };
}

final class ReceiptEntity extends Equatable {
  const ReceiptEntity({
    required this.id,
    required this.merchantName,
    required this.categorySlug,
    required this.categoryName,
    required this.purchaseDate,
    required this.totalCents,
    required this.currency,
    required this.items,
    required this.taxBreakdown,
    this.isDeductible = false,
    this.paymentMethod = 'Tarjeta EC',
    this.imageLocalPath,
    this.imageStoragePath,
  });

  factory ReceiptEntity.fromJson(Map<String, dynamic> json) {
    final dynamic rawCategory = json['categories'];
    final Map<String, dynamic>? categoryMap =
        rawCategory is Map<String, dynamic> ? rawCategory : null;
    final String slug = (categoryMap?['slug'] ??
            json['category_slug'] ??
            json['categorySlug'] ??
            'supermarket')
        .toString();
    final String categoryName = (categoryMap?['name_es'] ??
            json['category_name'] ??
            json['categoryName'] ??
            categoryLabelForSlug(slug))
        .toString();

    final dynamic rawItemsValue = json['items'] ?? json['receipt_items'];
    final List<dynamic> rawItems =
        rawItemsValue is List ? rawItemsValue : const <dynamic>[];
    final dynamic rawTaxesValue = json['tax_breakdown'] ?? json['taxBreakdown'];
    final List<dynamic> rawTaxes =
        rawTaxesValue is List ? rawTaxesValue : const <dynamic>[];

    final DateTime parsedDate = DateTime.tryParse(
          (json['purchase_date'] ?? json['purchaseDate'] ?? '').toString(),
        ) ??
        DateTime.now();

    final List<ReceiptLineItem> parsedItems = <ReceiptLineItem>[
      for (int i = 0; i < rawItems.length; i++)
        if (rawItems[i] is Map<String, dynamic>)
          ReceiptLineItem.fromJson(
            rawItems[i] as Map<String, dynamic>,
            fallbackIndex: i + 1,
          ),
    ]..sort(
        (ReceiptLineItem a, ReceiptLineItem b) =>
            a.lineIndex.compareTo(b.lineIndex),
      );

    return ReceiptEntity(
      id: (json['id'] ?? 'rcp-${DateTime.now().millisecondsSinceEpoch}').toString(),
      merchantName: (json['merchant_name'] ?? json['merchantName'] ?? 'Comercio').toString(),
      categorySlug: slug,
      categoryName: categoryName,
      purchaseDate: parsedDate,
      totalCents: _asInt(json['total_cents'] ?? json['totalCents']),
      currency: (json['currency'] ?? 'EUR').toString(),
      isDeductible: (json['is_deductible'] ?? json['isDeductible'] ?? false) == true,
      paymentMethod: (json['payment_method'] ?? json['paymentMethod'] ?? 'Tarjeta EC').toString(),
      imageLocalPath: (json['image_local_path'] ?? json['imageLocalPath'])?.toString(),
      imageStoragePath: (json['image_storage_path'] ?? json['imageStoragePath'])?.toString(),
      taxBreakdown: rawTaxes
          .whereType<Map<String, dynamic>>()
          .map(TaxBreakdownLine.fromJson)
          .toList(),
      items: parsedItems,
    );
  }

  final String id;
  final String merchantName;
  final String categorySlug;
  final String categoryName;
  final DateTime purchaseDate;
  final int totalCents;
  final String currency;
  final List<ReceiptLineItem> items;
  final List<TaxBreakdownLine> taxBreakdown;
  final bool isDeductible;
  final String paymentMethod;
  final String? imageLocalPath;
  final String? imageStoragePath;

  String get formattedDate => formattedDateForLocale('es');

  String formattedDateForLocale(String locale) {
    if (locale.toLowerCase().startsWith('en')) {
      const List<String> monthsEn = <String>[
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${monthsEn[purchaseDate.month - 1]} ${purchaseDate.day}, ${purchaseDate.year}';
    }
    const List<String> monthsEs = <String>[
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${purchaseDate.day} ${monthsEs[purchaseDate.month - 1]} ${purchaseDate.year}';
  }

  String get slashDate =>
      '${purchaseDate.day}/${purchaseDate.month}/${purchaseDate.year}';

  String get isoDate =>
      '${purchaseDate.year.toString().padLeft(4, '0')}-'
      '${purchaseDate.month.toString().padLeft(2, '0')}-'
      '${purchaseDate.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'merchant_name': merchantName,
    'category_slug': categorySlug,
    'category_name': categoryName,
    'purchase_date': isoDate,
    'total_cents': totalCents,
    'currency': currency,
    'is_deductible': isDeductible,
    'payment_method': paymentMethod,
    'image_local_path': imageLocalPath,
    'image_storage_path': imageStoragePath,
    'tax_breakdown': taxBreakdown.map((TaxBreakdownLine t) => t.toJson()).toList(),
    'items': items.map((ReceiptLineItem i) => i.toJson()).toList(),
  };

  ReceiptEntity copyWith({
    String? merchantName,
    String? categorySlug,
    String? categoryName,
    DateTime? purchaseDate,
    int? totalCents,
    String? currency,
    List<ReceiptLineItem>? items,
    List<TaxBreakdownLine>? taxBreakdown,
    bool? isDeductible,
    String? paymentMethod,
    String? imageLocalPath,
    String? imageStoragePath,
  }) {
    return ReceiptEntity(
      id: id,
      merchantName: merchantName ?? this.merchantName,
      categorySlug: categorySlug ?? this.categorySlug,
      categoryName: categoryName ?? this.categoryName,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      totalCents: totalCents ?? this.totalCents,
      currency: currency ?? this.currency,
      items: items ?? this.items,
      taxBreakdown: taxBreakdown ?? this.taxBreakdown,
      isDeductible: isDeductible ?? this.isDeductible,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      imageLocalPath: imageLocalPath ?? this.imageLocalPath,
      imageStoragePath: imageStoragePath ?? this.imageStoragePath,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    merchantName,
    categorySlug,
    categoryName,
    purchaseDate,
    totalCents,
    currency,
    items,
    taxBreakdown,
    isDeductible,
    paymentMethod,
    imageLocalPath,
    imageStoragePath,
  ];
}

final class StorePriceComparison extends Equatable {
  const StorePriceComparison({
    required this.storeName,
    required this.unitPriceCents,
    required this.purchaseDate,
  });

  final String storeName;
  final int unitPriceCents;
  final DateTime purchaseDate;

  @override
  List<Object?> get props => <Object?>[storeName, unitPriceCents, purchaseDate];
}

final class ProductPriceHistory extends Equatable {
  const ProductPriceHistory({
    required this.normalizedName,
    required this.canonicalTitle,
    required this.lowestPriceCents,
    required this.highestPriceCents,
    required this.lastPriceCents,
    required this.alertEnabled,
    required this.observations,
  });

  final String normalizedName;
  final String canonicalTitle;
  final int lowestPriceCents;
  final int highestPriceCents;
  final int lastPriceCents;
  final bool alertEnabled;
  final List<StorePriceComparison> observations;

  @override
  List<Object?> get props => <Object?>[
    normalizedName,
    canonicalTitle,
    lowestPriceCents,
    highestPriceCents,
    lastPriceCents,
    alertEnabled,
    observations,
  ];
}

final class BudgetEntity extends Equatable {
  const BudgetEntity({
    required this.id,
    required this.categorySlug,
    required this.categoryLabel,
    required this.monthlyLimitCents,
    required this.currentSpentCents,
    required this.alertThresholdPercent,
  });

  final String id;
  final String categorySlug;
  final String categoryLabel;
  final int monthlyLimitCents;
  final int currentSpentCents;
  final int alertThresholdPercent;

  double get progressRatio {
    if (monthlyLimitCents <= 0 || currentSpentCents <= 0) {
      return 0.0;
    }
    return currentSpentCents / monthlyLimitCents;
  }

  bool get isWarning =>
      progressRatio * 100 >= alertThresholdPercent && progressRatio < 1.0;

  bool get isOverBudget => progressRatio >= 1.0;

  @override
  List<Object?> get props => <Object?>[
    id,
    categorySlug,
    monthlyLimitCents,
    currentSpentCents,
    alertThresholdPercent,
  ];
}

enum AnalyticsPeriod { month, year, all }

final class MonthlySpendPoint extends Equatable {
  const MonthlySpendPoint({required this.label, required this.totalCents});
  final String label;
  final int totalCents;

  @override
  List<Object?> get props => <Object?>[label, totalCents];
}

final class CategorySpendPoint extends Equatable {
  const CategorySpendPoint({
    required this.categoryName,
    required this.totalCents,
    required this.shareRatio,
    this.categorySlug = '',
  });

  final String categorySlug;
  final String categoryName;
  final int totalCents;
  final double shareRatio;

  @override
  List<Object?> get props => <Object?>[categorySlug, categoryName, totalCents, shareRatio];
}

final class AnalyticsSummary extends Equatable {
  const AnalyticsSummary({
    required this.period,
    required this.ticketCount,
    required this.totalSpentCents,
    required this.averageTicketCents,
    required this.mostVisitedStoreName,
    required this.mostVisitedStoreCount,
    required this.mostExpensiveStoreName,
    required this.mostExpensiveStoreCents,
    required this.monthlySeries,
    required this.categorySeries,
    this.referenceDate,
    this.availableMonths = const <DateTime>[],
  });

  final AnalyticsPeriod period;
  final int ticketCount;
  final int totalSpentCents;
  final int averageTicketCents;
  final String mostVisitedStoreName;
  final int mostVisitedStoreCount;
  final String mostExpensiveStoreName;
  final int mostExpensiveStoreCents;
  final List<MonthlySpendPoint> monthlySeries;
  final List<CategorySpendPoint> categorySeries;
  final DateTime? referenceDate;
  final List<DateTime> availableMonths;

  @override
  List<Object?> get props => <Object?>[
    period,
    ticketCount,
    totalSpentCents,
    averageTicketCents,
    mostVisitedStoreName,
    mostVisitedStoreCount,
    mostExpensiveStoreName,
    mostExpensiveStoreCents,
    monthlySeries,
    categorySeries,
    referenceDate,
    availableMonths,
  ];
}
