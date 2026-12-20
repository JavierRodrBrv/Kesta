import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/kesta_categories.dart';
import '../../../../core/widgets/kesta_button_loader.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

/// S04 — Revisar / Editar Ticket (Line-by-Line AI Verification Editor con vista previa de foto)
class ReviewTicketScreen extends StatefulWidget {
  const ReviewTicketScreen({super.key});

  @override
  State<ReviewTicketScreen> createState() => _ReviewTicketScreenState();
}

class _ReviewTicketScreenState extends State<ReviewTicketScreen> {
  late TextEditingController _dateController;
  late TextEditingController _merchantController;
  String? _originalDraftId;
  bool _startedFromExisting = false;
  bool _saveSucceeded = false;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    final TicketsState state = context.read<TicketsCubit>().state;
    final ReceiptEntity? draft = state.activeDraft;
    _originalDraftId = draft?.id;
    _startedFromExisting = draft != null &&
        state.receipts.any((ReceiptEntity r) => r.id == draft.id);
    final DateTime initialDate = draft?.purchaseDate ?? DateTime.now();
    final bool isEn = state.user.preferredLocale.toLowerCase().startsWith('en');
    _dateController = TextEditingController(
      text: _formatSlashDate(initialDate, isEn: isEn),
    );
    _merchantController = TextEditingController(
      text: draft?.merchantName ?? '',
    );
  }

  String _formatSlashDate(DateTime date, {required bool isEn}) {
    final String d = date.day.toString().padLeft(2, '0');
    final String m = date.month.toString().padLeft(2, '0');
    return isEn ? '$m/$d/${date.year}' : '$d/$m/${date.year}';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _merchantController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final ReceiptEntity? draft = context.read<TicketsCubit>().state.activeDraft;
    final DateTime firstDate = DateTime(2000);
    final DateTime lastDate = DateTime(now.year + 2, 12, 31);
    DateTime initialDate = draft?.purchaseDate ?? now;
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }
    final ThemeData baseTheme = Theme.of(context);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: baseTheme.copyWith(
            colorScheme: baseTheme.colorScheme.copyWith(
              primary: AppColors.accent,
              surface: AppColors.surface,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      if (!mounted) return;
      final bool isEn = context.l10n.localeName == 'en';
      setState(() {
        _dateController.text = _formatSlashDate(picked, isEn: isEn);
      });
      context.read<TicketsCubit>().updateDraftDate(picked);
    }
  }

  DateTime? _parseStrictDate(String raw, {required bool isEn}) {
    final String dateStr = raw.trim();
    if (dateStr.isEmpty) return null;
    if (dateStr.contains('/')) {
      final List<String> parts = dateStr.split('/');
      if (parts.length != 3) return null;
      final int? p0 = int.tryParse(parts[0].trim());
      final int? p1 = int.tryParse(parts[1].trim());
      final int? year = int.tryParse(parts[2].trim());
      final int? month = isEn ? p0 : p1;
      final int? day = isEn ? p1 : p0;
      if (day == null || month == null || year == null) return null;
      if (year < 1900 || year > 2100) return null;
      final DateTime parsed = DateTime(year, month, day);
      if (parsed.day == day && parsed.month == month && parsed.year == year) {
        return parsed;
      }
      return null;
    }
    if (dateStr.contains('-')) {
      final List<String> parts = dateStr.split('-');
      if (parts.length != 3) return null;
      final int? year = int.tryParse(parts[0].trim());
      final int? month = int.tryParse(parts[1].trim());
      final int? day = int.tryParse(parts[2].trim());
      if (day == null || month == null || year == null) return null;
      if (year < 1900 || year > 2100) return null;
      final DateTime parsed = DateTime(year, month, day);
      if (parsed.day == day && parsed.month == month && parsed.year == year) {
        return parsed;
      }
      return null;
    }
    return null;
  }

  void _showValidationSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.danger,
        content: Text(
          message,
          style: AppTextStyles.smMedium.copyWith(color: AppColors.onAccent),
        ),
      ),
    );
  }

  Future<void> _confirmAndSave() async {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    if (cubit.state.status == TicketsStatus.saving) return;
    final AppLocalizations l10n = context.l10n;

    final String merchant = _merchantController.text.trim();
    if (merchant.isEmpty) {
      _showValidationSnackBar(l10n.reviewErrMerchantEmpty);
      return;
    }

    final DateTime? parsedDate = _parseStrictDate(
      _dateController.text,
      isEn: l10n.localeName == 'en',
    );
    if (parsedDate == null) {
      _showValidationSnackBar(l10n.reviewErrDateInvalid);
      return;
    }

    final ReceiptEntity? draft = cubit.state.activeDraft;
    if (draft == null || draft.items.isEmpty) {
      _showValidationSnackBar(l10n.reviewErrNoItems);
      return;
    }

    cubit.updateDraftMerchant(merchant);
    cubit.updateDraftDate(parsedDate);

    final bool ok = await cubit.saveDraftReceipt();
    if (!mounted) return;
    if (ok) {
      if (!_isFlutterTest) {
        setState(() => _saveSucceeded = true);
        await Future<void>.delayed(const Duration(milliseconds: 420));
        if (!mounted) return;
      }
      final String? savedId = cubit.state.selectedReceipt?.id;
      if (_startedFromExisting) {
        if (savedId != null &&
            savedId == _originalDraftId &&
            context.canPop()) {
          context.pop();
        } else if (savedId != null) {
          context.go('/');
          context.push('/tickets/$savedId');
        } else {
          context.go('/');
        }
      } else {
        if (savedId != null) {
          context.pushReplacement('/tickets/$savedId');
        } else {
          context.go('/');
        }
      }
    } else {
      _showValidationSnackBar(
        localizedFailureMessage(
          cubit.state.failure,
          l10n,
          fallback: cubit.state.errorMessage ?? l10n.reviewErrSaveFailed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (BuildContext context, TicketsState state) {
        final ReceiptEntity? draft = state.activeDraft;
        final bool isSaving = state.status == TicketsStatus.saving;

        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            leading: IconButton(
              tooltip: l10n.actionBack,
              icon: Icon(Icons.arrow_back_rounded, color: AppColors.accentText),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
            title: Text(l10n.reviewTitle),
            actions: <Widget>[
              if (isSaving || _saveSucceeded)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space16,
                  ),
                  child: Center(
                    child: KestaButtonStatusIcon(
                      state: _saveSucceeded
                          ? KestaButtonState.success
                          : KestaButtonState.loading,
                      size: 22,
                      color: AppColors.accentText,
                    ),
                  ),
                )
              else
                IconButton(
                  tooltip: l10n.reviewConfirmTooltip,
                  icon: Icon(Icons.check_rounded, color: AppColors.accentText),
                  onPressed: draft == null ? null : _confirmAndSave,
                ),
            ],
          ),
          body: draft == null
              ? Center(
                  child: Text(
                    l10n.reviewNoDraft,
                    style: AppTextStyles.sm,
                  ),
                )
              : _buildDraftBody(context, state, draft),
        );
      },
    );
  }

  Widget _buildDraftBody(
    BuildContext context,
    TicketsState state,
    ReceiptEntity draft,
  ) {
    final AppLocalizations l10n = context.l10n;
    final bool hasLocalPhoto = !kIsWeb &&
        draft.imageLocalPath != null &&
        !draft.imageLocalPath!.toLowerCase().endsWith('.pdf') &&
        File(draft.imageLocalPath!).existsSync();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppTokens.maxContentWidth,
        ),
        child: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.all(AppTokens.space16),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(AppTokens.space16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppTokens.borderLg,
                  ),
                  child: Column(
                    children: <Widget>[
                      if (hasLocalPhoto) ...<Widget>[
                        ClipRRect(
                          borderRadius: AppTokens.borderMd,
                          child: Image.file(
                            File(draft.imageLocalPath!),
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space12),
                      ],
                      DarkTextField(
                        label: l10n.reviewMerchantLabel,
                        controller: _merchantController,
                        nestedInSurface: true,
                        onChanged: (String val) {
                          context.read<TicketsCubit>().updateDraftMerchant(val);
                        },
                      ),
                      const SizedBox(height: AppTokens.space12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: DarkTextField(
                              label: l10n.reviewDateLabel,
                              controller: _dateController,
                              nestedInSurface: true,
                              onChanged: (String val) {
                                final DateTime? parsed = _parseStrictDate(
                                  val,
                                  isEn: l10n.localeName == 'en',
                                );
                                if (parsed != null) {
                                  context
                                      .read<TicketsCubit>()
                                      .updateDraftDate(parsed);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: AppTokens.space8),
                          IconButton.filledTonal(
                            tooltip: l10n.reviewPickDateTooltip,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surfaceElevated,
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppTokens.borderMd,
                              ),
                              padding: const EdgeInsets.all(AppTokens.space12),
                            ),
                            onPressed: _pickDate,
                            icon: Icon(
                              Icons.calendar_month_rounded,
                              color: AppColors.accentText,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space12),
                      _CategoryDropdownField(
                        selectedSlug: draft.categorySlug,
                        onChanged: (String slug) {
                          context.read<TicketsCubit>().updateDraftCategory(slug);
                        },
                      ),
                      const SizedBox(height: AppTokens.space12),
                      Material(
                        color: AppColors.bg,
                        borderRadius: AppTokens.borderSm,
                        clipBehavior: Clip.antiAlias,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: AppTokens.borderSm,
                            border: Border.all(color: AppColors.borderInput),
                          ),
                          child: SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space12,
                            ),
                            activeThumbColor: AppColors.accentText,
                            title: Text(
                              l10n.reviewDeductibleTitle,
                              style: AppTextStyles.smMedium,
                            ),
                            subtitle: Text(
                              l10n.reviewDeductibleSubtitle,
                              style: AppTextStyles.xs,
                            ),
                            value: draft.isDeductible,
                            onChanged: (bool val) {
                              context
                                  .read<TicketsCubit>()
                                  .updateDraftDeductible(val);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTokens.space12),
                      Material(
                        color: AppColors.bg,
                        borderRadius: AppTokens.borderSm,
                        clipBehavior: Clip.antiAlias,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: AppTokens.borderSm,
                            border: Border.all(color: AppColors.borderInput),
                          ),
                          child: SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space12,
                            ),
                            activeThumbColor: AppColors.accentText,
                            title: Text(
                              l10n.reviewRecurringTitle,
                              style: AppTextStyles.smMedium,
                            ),
                            subtitle: Text(
                              l10n.reviewRecurringSubtitle(
                                draft.purchaseDate.day,
                              ),
                              style: AppTextStyles.xs,
                            ),
                            value: draft.isRecurring,
                            onChanged: (bool val) {
                              context
                                  .read<TicketsCubit>()
                                  .updateDraftRecurring(val);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space16,
                0,
                AppTokens.space16,
                AppTokens.space16,
              ),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space16,
                    vertical: AppTokens.space12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppTokens.borderMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.reviewTicketTotalLabel,
                            style: AppTextStyles.xs,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.homeProductCount(draft.items.length),
                            style: AppTextStyles.xs.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        formatCents(
                          draft.totalCents,
                          currency: state.user.defaultCurrency,
                        ),
                        style: AppTextStyles.lg.copyWith(
                          color: AppColors.accentText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space20,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      l10n.reviewProductsHeader,
                      style: AppTextStyles.baseSemiBold,
                    ),
                    PrimaryGradientButton(
                      label: l10n.actionAdd,
                      icon: Icons.add_circle_outline_rounded,
                      isCompact: true,
                      onPressed: () =>
                          context.read<TicketsCubit>().addDraftLineItem(),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space16,
                AppTokens.space12,
                AppTokens.space16,
                AppTokens.space48,
              ),
              sliver: SliverList.separated(
                itemCount: draft.items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppTokens.space16),
                itemBuilder: (BuildContext context, int index) {
                  final ReceiptLineItem item = draft.items[index];
                  return _EditableLineItemCardWidget(
                    key: ValueKey<String>(item.id),
                    index: index,
                    item: item,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableLineItemCardWidget extends StatefulWidget {
  const _EditableLineItemCardWidget({
    required this.index,
    required this.item,
    super.key,
  });

  final int index;
  final ReceiptLineItem item;

  @override
  State<_EditableLineItemCardWidget> createState() =>
      _EditableLineItemCardWidgetState();
}

class _EditableLineItemCardWidgetState
    extends State<_EditableLineItemCardWidget> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _priceKgCtrl;
  late final TextEditingController _totalCtrl;
  bool _lastEditedTotal = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.item.rawName);
    _qtyCtrl = TextEditingController(
      text: widget.item.quantity.toStringAsFixed(0),
    );
    _unitCtrl = TextEditingController(
      text: (widget.item.unitPriceCents / 100).toStringAsFixed(2),
    );
    final int millis = (widget.item.weightKg * 1000).round();
    _weightCtrl = TextEditingController(
      text: millis % 10 != 0
          ? widget.item.weightKg.toStringAsFixed(3)
          : widget.item.weightKg.toStringAsFixed(2),
    );
    _priceKgCtrl = TextEditingController(
      text: (widget.item.pricePerKgCents / 100).toStringAsFixed(2),
    );
    _totalCtrl = TextEditingController(
      text: (widget.item.totalPriceCents / 100).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    _weightCtrl.dispose();
    _priceKgCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  double? _parseDecimal(String raw) {
    final String normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  void _onNameChanged(String val) {
    context.read<TicketsCubit>().updateDraftLineItem(
      widget.index,
      widget.item.copyWith(
        rawName: val,
        normalizedName: normalizeProductName(val),
      ),
    );
  }

  void _onTotalChanged(String val) {
    _lastEditedTotal = true;
    final double? parsedTotal = _parseDecimal(val);
    if (parsedTotal == null || parsedTotal < 0) return;

    final int totalCents = (parsedTotal * 100).round();
    final double qty = _parseDecimal(_qtyCtrl.text) ?? 1.0;
    final double weight = _parseDecimal(_weightCtrl.text) ?? 0.0;
    final int kgCents = ((_parseDecimal(_priceKgCtrl.text) ?? 0.0) * 100).round();
    int unitCents = ((_parseDecimal(_unitCtrl.text) ?? 0.0) * 100).round();

    if (weight <= 0 && qty > 0) {
      unitCents = (totalCents / qty).round();
      _unitCtrl.text = (unitCents / 100).toStringAsFixed(2);
    }

    context.read<TicketsCubit>().updateDraftLineItem(
      widget.index,
      widget.item.copyWith(
        rawName: _nameCtrl.text,
        normalizedName: normalizeProductName(_nameCtrl.text),
        quantity: qty,
        unitPriceCents: unitCents,
        weightKg: weight,
        pricePerKgCents: kgCents,
        totalPriceCents: totalCents,
      ),
    );
  }

  void _onComponentChanged(String _) {
    _lastEditedTotal = false;
    final double qty = _parseDecimal(_qtyCtrl.text) ?? 1.0;
    final int unitCents =
        ((_parseDecimal(_unitCtrl.text) ?? 0.0) * 100).round();
    final double weight = _parseDecimal(_weightCtrl.text) ?? 0.0;
    final int kgCents =
        ((_parseDecimal(_priceKgCtrl.text) ?? 0.0) * 100).round();
    final int computedTotal = weight > 0 && kgCents > 0
        ? (weight * kgCents).round()
        : (qty * unitCents).round();
    _totalCtrl.text = (computedTotal / 100).toStringAsFixed(2);

    context.read<TicketsCubit>().updateDraftLineItem(
      widget.index,
      widget.item.copyWith(
        rawName: _nameCtrl.text,
        normalizedName: normalizeProductName(_nameCtrl.text),
        quantity: qty,
        unitPriceCents: unitCents,
        weightKg: weight,
        pricePerKgCents: kgCents,
        totalPriceCents: computedTotal,
      ),
    );
  }

  void _syncItem() {
    if (_lastEditedTotal) {
      final double? parsedTotal = _parseDecimal(_totalCtrl.text);
      if (parsedTotal != null && parsedTotal >= 0) {
        _onTotalChanged(_totalCtrl.text);
        return;
      }
    }
    _onComponentChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppTokens.borderMd,
        border: Border.all(color: AppColors.borderInput),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('#${widget.item.lineIndex}', style: AppTextStyles.smMedium),
              IconButton(
                tooltip: l10n.reviewDeleteItemTooltip(widget.item.lineIndex),
                onPressed: () => context
                    .read<TicketsCubit>()
                    .removeDraftLineItem(widget.index),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          DarkTextField(
            label: l10n.reviewItemNameLabel,
            controller: _nameCtrl,
            nestedInSurface: true,
            onChanged: _onNameChanged,
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: <Widget>[
              Expanded(
                child: DarkTextField(
                  label: l10n.reviewItemQtyLabel,
                  controller: _qtyCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                  onChanged: _onComponentChanged,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: DarkTextField(
                  label: l10n.reviewItemUnitPriceLabel,
                  controller: _unitCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                  onChanged: _onComponentChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: <Widget>[
              Expanded(
                child: DarkTextField(
                  label: l10n.reviewItemWeightLabel,
                  controller: _weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                  onChanged: _onComponentChanged,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: DarkTextField(
                  label: l10n.reviewItemPricePerKgLabel,
                  controller: _priceKgCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                  onChanged: _onComponentChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: <Widget>[
              Expanded(
                child: DarkTextField(
                  label: l10n.reviewItemTotalPriceLabel,
                  controller: _totalCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                  onChanged: _onTotalChanged,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              TextButton.icon(
                onPressed: _syncItem,
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: Text(l10n.reviewRecalculate),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryDropdownField extends StatelessWidget {
  const _CategoryDropdownField({
    required this.selectedSlug,
    required this.onChanged,
  });

  final String selectedSlug;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<KestaDropdownOption<String>> options = kestaCategories
        .map(
          (KestaCategoryMeta c) => KestaDropdownOption<String>(
            value: c.slug,
            label: localizedCategoryLabel(c.slug, l10n),
            icon: c.icon,
          ),
        )
        .toList();
    final String safeValue = options.any(
      (KestaDropdownOption<String> o) => o.value == selectedSlug,
    )
        ? selectedSlug
        : 'other';
    return KestaDropdownField<String>(
      label: l10n.reviewCategoryLabel,
      sheetTitle: l10n.reviewCategorySheetTitle,
      value: safeValue,
      options: options,
      nestedInSurface: true,
      onChanged: onChanged,
    );
  }
}