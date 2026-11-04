import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// 1. FloatingBottomDock — 3-item capsule navigation with elevated center AI Scanner button.
class FloatingBottomDock extends StatelessWidget {
  const FloatingBottomDock({
    required this.selectedIndex,
    required this.onTabSelected,
    required this.onScanPressed,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onScanPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Navegación principal',
      child: SizedBox(
        height: 76,
        width: 280,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: <Widget>[
            Container(
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppTokens.borderPill,
                border: Border.all(color: AppColors.border),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x8F000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: IconButton(
                      tooltip: 'Inicio',
                      onPressed: () => onTabSelected(0),
                      icon: Icon(
                        Icons.home_outlined,
                        color: selectedIndex == 0
                            ? AppColors.accentText
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 64),
                  Expanded(
                    child: IconButton(
                      tooltip: 'Estadísticas',
                      onPressed: () => onTabSelected(1),
                      icon: Icon(
                        Icons.bar_chart_rounded,
                        color: selectedIndex == 1
                            ? AppColors.accentText
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 4,
              child: Semantics(
                button: true,
                label: 'Escanear ticket con IA',
                child: Material(
                  color: AppColors.accent,
                  shape: const CircleBorder(),
                  elevation: 8,
                  shadowColor: AppColors.accent.withValues(alpha: 0.5),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onScanPressed,
                    child: const SizedBox(
                      width: 56,
                      height: 56,
                      child: Icon(
                        Icons.crop_free_rounded,
                        color: AppColors.onAccent,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 2. PrimaryGradientButton — Full-width gradient CTA or compact action pill.
class PrimaryGradientButton extends StatelessWidget {
  const PrimaryGradientButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isCompact = false,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isCompact;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: isCompact ? AppTokens.borderPill : AppTokens.borderMd,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius:
                  isCompact ? AppTokens.borderPill : AppTokens.borderMd,
              onTap: enabled ? onPressed : null,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? AppTokens.space12 : AppTokens.space20,
                  vertical: isCompact ? AppTokens.space8 : AppTokens.space16,
                ),
                child: Row(
                  mainAxisSize: isCompact ? MainAxisSize.min : MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onAccent,
                        ),
                      )
                    else if (icon != null) ...<Widget>[
                      Icon(icon, size: 18, color: AppColors.onAccent),
                      const SizedBox(width: AppTokens.space8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.smMedium.copyWith(
                          color: AppColors.onAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 4. DarkTextField — Accessible labeled dark input field.
class DarkTextField extends StatelessWidget {
  const DarkTextField({
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.nestedInSurface = false,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final bool nestedInSurface;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: AppTextStyles.xs),
        const SizedBox(height: AppTokens.space4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: AppTextStyles.sm,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTextStyles.sm.copyWith(color: AppColors.textMuted),
            filled: true,
            fillColor: nestedInSurface ? AppColors.bg : AppColors.surface,
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space12,
              vertical: AppTokens.space12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppTokens.borderSm,
              borderSide: BorderSide(color: AppColors.borderInput),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppTokens.borderSm,
              borderSide: BorderSide(color: AppColors.accentText, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

/// 6. ProductLineCard — Item row in S05 (Detalles del Ticket) that opens S08 Price History.
class ProductLineCard extends StatelessWidget {
  const ProductLineCard({
    required this.productName,
    required this.quantityLabel,
    required this.formattedPrice,
    required this.onTap,
    super.key,
  });

  final String productName;
  final String quantityLabel;
  final String formattedPrice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$productName, $quantityLabel, $formattedPrice. Toca para comparar precios',
      child: Material(
        color: AppColors.surface,
        borderRadius: AppTokens.borderMd,
        child: InkWell(
          borderRadius: AppTokens.borderMd,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: AppTokens.space12,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(productName, style: AppTextStyles.base),
                      const SizedBox(height: AppTokens.space4),
                      Text(quantityLabel, style: AppTextStyles.xs),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Text(formattedPrice, style: AppTextStyles.amountAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 7. ReceiptSummaryCard — Ticket row in S02 (Home) and S06 (Search).
class ReceiptSummaryCard extends StatelessWidget {
  const ReceiptSummaryCard({
    required this.merchantName,
    required this.formattedDate,
    required this.formattedTotal,
    required this.onTap,
    this.categorySlug,
    this.categoryName,
    this.itemCount,
    this.paymentMethod,
    this.onLongPress,
    super.key,
  });

  final String merchantName;
  final String formattedDate;
  final String formattedTotal;
  final VoidCallback onTap;
  final String? categorySlug;
  final String? categoryName;
  final int? itemCount;
  final String? paymentMethod;
  final VoidCallback? onLongPress;

  IconData _categoryIcon(String? slug) {
    return switch (slug) {
      'supermarket' => Icons.shopping_cart_outlined,
      'restaurant' => Icons.restaurant_rounded,
      'health' => Icons.medical_services_outlined,
      'shopping' => Icons.shopping_bag_outlined,
      'transport' => Icons.directions_car_outlined,
      'entertainment' => Icons.movie_outlined,
      _ => Icons.receipt_long_rounded,
    };
  }

  Color _categoryColor(String? slug) {
    return switch (slug) {
      'supermarket' => const Color(0xFF10B981),
      'restaurant' => const Color(0xFFF59E0B),
      'health' => const Color(0xFF38BDF8),
      'shopping' => const Color(0xFFA78BFA),
      'transport' => const Color(0xFF818CF8),
      _ => AppColors.accentText,
    };
  }

  @override
  Widget build(BuildContext context) {
    final IconData icon = _categoryIcon(categorySlug);
    final Color iconColor = _categoryColor(categorySlug);

    return Semantics(
      button: true,
      label: 'Ticket de $merchantName, $formattedDate, total $formattedTotal',
      child: Material(
        color: AppColors.surface,
        borderRadius: AppTokens.borderMd,
        child: InkWell(
          borderRadius: AppTokens.borderMd,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: Row(
              children: <Widget>[
                if (categorySlug != null) ...<Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.12),
                      borderRadius: AppTokens.borderMd,
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  const SizedBox(width: AppTokens.space12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        merchantName,
                        style: AppTextStyles.baseSemiBold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        itemCount != null && itemCount! > 0
                            ? '$formattedDate • $itemCount ${itemCount == 1 ? "prod." : "prods."}'
                            : formattedDate,
                        style: AppTextStyles.xs,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Text(formattedTotal, style: AppTextStyles.amountAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 8. SegmentedPeriodSelector — 3-tab period switcher in S07 (Estadísticas).
class SegmentedPeriodSelector extends StatelessWidget {
  const SegmentedPeriodSelector({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List<Widget>.generate(labels.length, (int index) {
        final bool isSelected = index == selectedIndex;
        return Expanded(
          child: Semantics(
            selected: isSelected,
            button: true,
            child: GestureDetector(
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: AppTokens.motionFast,
                curve: AppTokens.motionCurve,
                padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.surfaceElevated
                      : Colors.transparent,
                  borderRadius: AppTokens.borderMd,
                ),
                alignment: Alignment.center,
                child: Text(
                  labels[index],
                  style: AppTextStyles.smMedium.copyWith(
                    color: isSelected
                        ? AppColors.accentText
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// 9. KpiSummaryCard — 3-metric summary row in S07 (Tickets, Total gastado, Promedio).
class KpiSummaryCard extends StatelessWidget {
  const KpiSummaryCard({
    required this.ticketCount,
    required this.totalSpent,
    required this.averageSpent,
    super.key,
  });

  final String ticketCount;
  final String totalSpent;
  final String averageSpent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppTokens.borderLg,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _KpiColumn(
              icon: Icons.receipt_long_outlined,
              value: ticketCount,
              label: 'Tickets',
            ),
          ),
          Expanded(
            child: _KpiColumn(
              icon: Icons.payments_outlined,
              value: totalSpent,
              label: 'Total gastado',
            ),
          ),
          Expanded(
            child: _KpiColumn(
              icon: Icons.calculate_outlined,
              value: averageSpent,
              label: 'Promedio',
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiColumn extends StatelessWidget {
  const _KpiColumn({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.accentText, size: 22),
          ),
          const SizedBox(height: AppTokens.space12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: AppTextStyles.baseSemiBold),
          ),
          const SizedBox(height: AppTokens.space4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: AppTextStyles.xs),
          ),
        ],
      ),
    );
  }
}