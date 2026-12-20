import 'package:material_ui/material_ui.dart';
import '../../l10n/app_localizations.dart';
import '../localization/l10n_extension.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/kesta_categories.dart';
import 'kesta_button_loader.dart';
import 'kesta_motion.dart';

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
    final AppLocalizations l10n = context.l10n;
    return Semantics(
      container: true,
      label: l10n.localeName == 'en'
          ? 'Main navigation'
          : 'Navegación principal',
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
                    child: _DockNavItem(
                      tooltip: l10n.navHome,
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      isSelected: selectedIndex == 0,
                      onTap: () => onTabSelected(0),
                    ),
                  ),
                  const SizedBox(width: 64),
                  Expanded(
                    child: _DockNavItem(
                      tooltip: l10n.navAnalytics,
                      icon: Icons.bar_chart_rounded,
                      activeIcon: Icons.bar_chart_rounded,
                      isSelected: selectedIndex == 1,
                      onTap: () => onTabSelected(1),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 4,
              child: TactilePress(
                pressedScale: 0.90,
                heavyHaptic: true,
                child: Semantics(
                  button: true,
                  label: l10n.navScanReceipt,
                  child: Material(
                    color: AppColors.accent,
                    shape: const CircleBorder(),
                    elevation: 8,
                    shadowColor: AppColors.accent.withValues(alpha: 0.55),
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
            ),
          ],
        ),
      ),
    );
  }
}

class _DockNavItem extends StatelessWidget {
  const _DockNavItem({
    required this.tooltip,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactilePress(
      pressedScale: 0.90,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: AppTokens.borderPill,
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                AnimatedScale(
                  scale: isSelected ? 1.1 : 1.0,
                  duration: AppTokens.motionBase,
                  curve: Curves.easeOutBack,
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    color: isSelected
                        ? AppColors.accentText
                        : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedContainer(
                  duration: AppTokens.motionBase,
                  curve: AppTokens.motionCurve,
                  height: 3,
                  width: isSelected ? 16 : 0,
                  decoration: BoxDecoration(
                    color: AppColors.accentText,
                    borderRadius: AppTokens.borderPill,
                  ),
                ),
              ],
            ),
          ),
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
    this.isSuccess = false,
    this.loadingLabel,
    this.successLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isCompact;
  final bool isLoading;
  final bool isSuccess;
  final String? loadingLabel;
  final String? successLabel;

  static const LinearGradient _successGradient = LinearGradient(
    colors: <Color>[Color(0xFF16A34A), Color(0xFF38E29D)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading && !isSuccess;
    final String effectiveLabel = isSuccess
        ? (successLabel ?? label)
        : (isLoading ? (loadingLabel ?? label) : label);
    final KestaButtonState buttonState = isSuccess
        ? KestaButtonState.success
        : (isLoading ? KestaButtonState.loading : KestaButtonState.idle);

    return TactilePress(
      pressedScale: 0.965,
      heavyHaptic: true,
      enabled: enabled,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: effectiveLabel,
        child: AnimatedOpacity(
          duration: AppTokens.motionFast,
          opacity: (enabled || isLoading || isSuccess) ? 1.0 : 0.45,
          child: AnimatedContainer(
            duration: AppTokens.motionBase,
            curve: AppTokens.motionCurve,
            decoration: BoxDecoration(
              gradient: isSuccess ? _successGradient : AppColors.primaryGradient,
              borderRadius: isCompact ? AppTokens.borderPill : AppTokens.borderMd,
              boxShadow: (enabled || isLoading || isSuccess)
                  ? <BoxShadow>[
                      BoxShadow(
                        color: (isSuccess ? AppColors.accentText : AppColors.accent)
                            .withValues(alpha: 0.30),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const <BoxShadow>[],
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
                      AnimatedSwitcher(
                        duration: AppTokens.motionFast,
                        child: buttonState != KestaButtonState.idle
                            ? Padding(
                                key: ValueKey<KestaButtonState>(buttonState),
                                padding: const EdgeInsets.only(
                                  right: AppTokens.space8,
                                ),
                                child: KestaButtonStatusIcon(
                                  state: buttonState,
                                  size: 20,
                                  color: AppColors.onAccent,
                                ),
                              )
                            : icon != null
                                ? Padding(
                                    key: ValueKey<IconData>(icon!),
                                    padding: const EdgeInsets.only(
                                      right: AppTokens.space8,
                                    ),
                                    child: Icon(
                                      icon,
                                      size: 18,
                                      color: AppColors.onAccent,
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey<String>('empty'),
                                  ),
                      ),
                      Flexible(
                        child: Text(
                          effectiveLabel,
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
      ),
    );
  }
}

/// 3. SecondaryActionButton — Full-width rounded action button matching
/// [PrimaryGradientButton] geometry (`borderMd`, `space16` vertical padding,
/// `TactilePress`) for secondary and destructive actions.
class SecondaryActionButton extends StatelessWidget {
  const SecondaryActionButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isDestructive = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color foreground = isDestructive ? AppColors.danger : AppColors.text;
    final Color background = isDestructive
        ? AppColors.danger.withValues(alpha: 0.10)
        : AppColors.surface;
    final Color borderColor = isDestructive
        ? AppColors.danger.withValues(alpha: 0.35)
        : AppColors.border;

    return TactilePress(
      pressedScale: 0.965,
      enabled: enabled,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: AnimatedOpacity(
          duration: AppTokens.motionFast,
          opacity: enabled ? 1.0 : 0.45,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              borderRadius: AppTokens.borderMd,
              border: Border.all(color: borderColor),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: AppTokens.borderMd,
                onTap: enabled ? onPressed : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space20,
                    vertical: AppTokens.space16,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      if (icon != null) ...<Widget>[
                        Icon(icon, size: 18, color: foreground),
                        const SizedBox(width: AppTokens.space8),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.smMedium.copyWith(
                            color: foreground,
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
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final bool nestedInSurface;
  final ValueChanged<String>? onChanged;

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
          onChanged: onChanged,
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

/// Option model for [KestaDropdownField].
class KestaDropdownOption<T> {
  const KestaDropdownOption({
    required this.value,
    required this.label,
    this.icon,
    this.subtitle,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? subtitle;
}

/// 5. KestaDropdownField — Reusable Kesta-styled selector matching [DarkTextField]
/// with a themed bottom-sheet picker.
class KestaDropdownField<T> extends StatelessWidget {
  const KestaDropdownField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.nestedInSurface = false,
    this.sheetTitle,
    super.key,
  });

  final String label;
  final T value;
  final List<KestaDropdownOption<T>> options;
  final ValueChanged<T> onChanged;
  final bool nestedInSurface;
  final String? sheetTitle;

  Future<void> _openPicker(BuildContext context) async {
    final T? picked = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusLg),
        ),
      ),
      builder: (BuildContext sheetContext) {
        final double maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.65;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space20,
                AppTokens.space12,
                AppTokens.space20,
                AppTokens.space20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderInput,
                        borderRadius: AppTokens.borderPill,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),
                  Text(
                    sheetTitle ?? label,
                    style: AppTextStyles.baseSemiBold,
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: options.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTokens.space8),
                      itemBuilder: (BuildContext _, int index) {
                        final KestaDropdownOption<T> opt = options[index];
                        final bool isSelected = opt.value == value;
                        return Material(
                          color: isSelected
                              ? AppColors.accent.withValues(alpha: 0.14)
                              : AppColors.surfaceElevated,
                          borderRadius: AppTokens.borderMd,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => Navigator.of(sheetContext).pop(opt.value),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space12,
                                vertical: AppTokens.space12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: AppTokens.borderMd,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.accentText
                                      : AppColors.border,
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  if (opt.icon != null) ...<Widget>[
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.accent
                                            : AppColors.surface,
                                        borderRadius: AppTokens.borderSm,
                                      ),
                                      child: Icon(
                                        opt.icon,
                                        size: 18,
                                        color: isSelected
                                            ? AppColors.onAccent
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(width: AppTokens.space12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          opt.label,
                                          style: isSelected
                                              ? AppTextStyles.smMedium.copyWith(
                                                  color: AppColors.accentText,
                                                )
                                              : AppTextStyles.smMedium,
                                        ),
                                        if (opt.subtitle != null) ...<Widget>[
                                          const SizedBox(height: 2),
                                          Text(
                                            opt.subtitle!,
                                            style: AppTextStyles.xs,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 20,
                                      color: AppColors.accentText,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (picked != null && picked != value) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final KestaDropdownOption<T> current = options.firstWhere(
      (KestaDropdownOption<T> o) => o.value == value,
      orElse: () => options.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: AppTextStyles.xs),
        const SizedBox(height: AppTokens.space4),
        Material(
          color: nestedInSurface ? AppColors.bg : AppColors.surface,
          borderRadius: AppTokens.borderSm,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openPicker(context),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12,
                vertical: AppTokens.space12,
              ),
              decoration: BoxDecoration(
                borderRadius: AppTokens.borderSm,
                border: Border.all(color: AppColors.borderInput),
              ),
              child: Row(
                children: <Widget>[
                  if (current.icon != null) ...<Widget>[
                    Icon(
                      current.icon,
                      size: 18,
                      color: AppColors.accentText,
                    ),
                    const SizedBox(width: AppTokens.space8),
                  ],
                  Expanded(
                    child: Text(
                      current.label,
                      style: AppTextStyles.sm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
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
    final AppLocalizations l10n = context.l10n;
    return TactilePress(
      pressedScale: 0.98,
      child: Semantics(
        button: true,
        label:
            '$productName, $quantityLabel, $formattedPrice. ${l10n.detailsProductsHint}',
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
    this.isRecurring = false,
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
  final bool isRecurring;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final KestaCategoryMeta meta = kestaCategoryBySlug(categorySlug);
    final IconData icon = meta.icon;
    final Color iconColor = meta.badgeColor;
    final String categoryLabel = localizedCategoryLabel(categorySlug, l10n);

    return TactilePress(
      pressedScale: 0.98,
      child: Semantics(
        button: true,
        label: isRecurring
            ? '$merchantName, ${l10n.recurringBadgeShort}, $categoryLabel, $formattedDate, $formattedTotal'
            : '$merchantName, $categoryLabel, $formattedDate, $formattedTotal',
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
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                merchantName,
                                style: AppTextStyles.baseSemiBold,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isRecurring) ...<Widget>[
                              const SizedBox(width: AppTokens.space8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.space8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: AppTokens.borderPill,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.repeat_rounded,
                                      size: 12,
                                      color: AppColors.accentText,
                                    ),
                                    const SizedBox(width: AppTokens.space4),
                                    Text(
                                      l10n.recurringBadgeShort,
                                      style: AppTextStyles.xs.copyWith(
                                        color: AppColors.accentText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppTokens.space4),
                        Text(
                          itemCount != null && itemCount! > 0
                              ? '$formattedDate • ${l10n.homeProductCount(itemCount!)}'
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
      ),
    );
  }
}

/// 8. SegmentedPeriodSelector — 3-tab period switcher with sliding pill indicator in S07.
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
    final int count = labels.isEmpty ? 1 : labels.length;
    final int clampedIndex = selectedIndex.clamp(0, count - 1);

    return Container(
      padding: const EdgeInsets.all(AppTokens.space4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppTokens.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double segmentWidth = constraints.maxWidth / count;
          return Stack(
            children: <Widget>[
              AnimatedPositioned(
                duration: AppTokens.motionBase,
                curve: AppTokens.motionCurve,
                left: clampedIndex * segmentWidth,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: AppTokens.borderSm,
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
              Row(
                children: List<Widget>.generate(labels.length, (int index) {
                  final bool isSelected = index == clampedIndex;
                  return Expanded(
                    child: TactilePress(
                      pressedScale: 0.96,
                      child: Semantics(
                        selected: isSelected,
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppTokens.space8,
                            ),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: AppTokens.motionFast,
                                curve: AppTokens.motionCurve,
                                style: AppTextStyles.smMedium.copyWith(
                                  color: isSelected
                                      ? AppColors.accentText
                                      : AppColors.textMuted,
                                ),
                                child: Text(labels[index]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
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
    final AppLocalizations l10n = context.l10n;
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
              label: l10n.analyticsKpiTickets,
            ),
          ),
          Expanded(
            child: _KpiColumn(
              icon: Icons.payments_outlined,
              value: totalSpent,
              label: l10n.analyticsKpiTotal,
            ),
          ),
          Expanded(
            child: _KpiColumn(
              icon: Icons.calculate_outlined,
              value: averageSpent,
              label: l10n.analyticsKpiAvg,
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
            child: AnimatedMetricText(value, style: AppTextStyles.baseSemiBold),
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