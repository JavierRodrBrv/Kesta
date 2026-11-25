import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// Single Source of Truth (SSoT) for Kesta ticket & budget categories.
/// Shared across Home (S02), Review/Edit (S04), Details (S05), Search (S06),
/// Budgets (S09) and ReceiptSummaryCard icons.
final class KestaCategoryMeta {
  const KestaCategoryMeta({
    required this.slug,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.badgeColor,
  });

  final String slug;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color badgeColor;
}

const List<KestaCategoryMeta> kestaCategories = <KestaCategoryMeta>[
  KestaCategoryMeta(
    slug: 'supermarket',
    label: 'Supermercado',
    shortLabel: 'Supermercado',
    icon: Icons.shopping_cart_rounded,
    badgeColor: Color(0xFF10B981),
  ),
  KestaCategoryMeta(
    slug: 'restaurant',
    label: 'Restaurantes y Cafés',
    shortLabel: 'Restaurantes',
    icon: Icons.restaurant_rounded,
    badgeColor: Color(0xFFF59E0B),
  ),
  KestaCategoryMeta(
    slug: 'shopping',
    label: 'Compras y Hogar',
    shortLabel: 'Compras',
    icon: Icons.shopping_bag_rounded,
    badgeColor: Color(0xFF6366F1),
  ),
  KestaCategoryMeta(
    slug: 'fuel',
    label: 'Gasolinera y Transporte',
    shortLabel: 'Gasolinera',
    icon: Icons.local_gas_station_rounded,
    badgeColor: Color(0xFF0EA5E9),
  ),
  KestaCategoryMeta(
    slug: 'health',
    label: 'Salud y Farmacia',
    shortLabel: 'Salud',
    icon: Icons.medical_services_rounded,
    badgeColor: Color(0xFFEF4444),
  ),
  KestaCategoryMeta(
    slug: 'services',
    label: 'Servicios y Facturas',
    shortLabel: 'Servicios',
    icon: Icons.receipt_long_rounded,
    badgeColor: Color(0xFF8B5CF6),
  ),
  KestaCategoryMeta(
    slug: 'other',
    label: 'Otros Gastos',
    shortLabel: 'Otros',
    icon: Icons.category_rounded,
    badgeColor: AppColors.accent,
  ),
];

/// Resolves canonical [KestaCategoryMeta] for any slug (including legacy aliases).
KestaCategoryMeta kestaCategoryBySlug(String? slug) {
  final String normalized = (slug ?? '').trim().toLowerCase();
  final String canonical = switch (normalized) {
    'transport' => 'fuel',
    'entertainment' => 'other',
    _ => normalized,
  };
  for (final KestaCategoryMeta meta in kestaCategories) {
    if (meta.slug == canonical) return meta;
  }
  return kestaCategories.last;
}
