import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/kesta_categories.dart';
import '../../../../core/widgets/kesta_loading_widgets.dart';
import '../../../../core/widgets/kesta_motion.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

typedef _RecurringFormResult = ({
  String merchantName,
  String categorySlug,
  int amountCents,
  int dayOfMonth,
  bool isDeductible,
});

/// S12 — Gastos Recurrentes (Suscripciones y Gastos Fijos Mensuales)
class RecurringExpensesScreen extends StatelessWidget {
  const RecurringExpensesScreen({super.key});

  Future<void> _openFormDialog(
    BuildContext context, {
    required String currency,
    RecurringExpenseEntity? existing,
  }) async {
    final _RecurringFormResult? result = await showDialog<_RecurringFormResult>(
      context: context,
      builder: (BuildContext ctx) => _RecurringExpenseFormDialog(
        currency: currency,
        existing: existing,
      ),
    );
    if (result == null || !context.mounted) return;

    final TicketsCubit cubit = context.read<TicketsCubit>();
    final bool ok = await cubit.saveRecurringExpense(
      seriesId: existing?.seriesId,
      merchantName: result.merchantName,
      categorySlug: result.categorySlug,
      amountCents: result.amountCents,
      dayOfMonth: result.dayOfMonth,
      isDeductible: result.isDeductible,
    );
    if (!ok && context.mounted) {
      final AppLocalizations l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            localizedFailureMessage(
              cubit.state.failure,
              l10n,
              fallback: cubit.state.errorMessage ?? l10n.recurringSaveError,
            ),
            style: AppTextStyles.smMedium.copyWith(color: AppColors.onAccent),
          ),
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
        final String currency = state.user.defaultCurrency;
        final List<RecurringExpenseEntity> series = state.recurringSeries;
        final List<RecurringExpenseEntity> activeSeries = series
            .where((RecurringExpenseEntity item) => item.isActive)
            .toList();
        final int monthlyTotalCents = activeSeries.fold<int>(
          0,
          (int acc, RecurringExpenseEntity item) => acc + item.amountCents,
        );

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
            title: Text(l10n.recurringTitle),
            actions: <Widget>[
              IconButton(
                tooltip: l10n.recurringAddTooltip,
                icon: Icon(Icons.add_rounded, color: AppColors.accentText),
                onPressed: () => _openFormDialog(context, currency: currency),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: CustomScrollView(
                slivers: <Widget>[
                  if (state.status == TicketsStatus.loading &&
                      state.recurringSeries.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppTokens.space20,
                        AppTokens.space20,
                        AppTokens.space20,
                        AppTokens.space32,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: RecurringSkeletonList(),
                      ),
                    )
                  else ...<Widget>[
                    SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.space20,
                      AppTokens.space20,
                      AppTokens.space20,
                      AppTokens.space16,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(AppTokens.space20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppTokens.borderLg,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.accent.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: AppTokens.borderMd,
                                    ),
                                    child: Icon(
                                      Icons.repeat_rounded,
                                      color: AppColors.accentText,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: AppTokens.space12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          l10n.recurringMonthlyTotalLabel,
                                          style: AppTextStyles.xs,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: AppTokens.space4),
                                        AnimatedMetricText(
                                          formatCents(
                                            monthlyTotalCents,
                                            currency: currency,
                                          ),
                                          style: AppTextStyles.amountAccent,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppTokens.space8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space12,
                                vertical: AppTokens.space4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: AppTokens.borderPill,
                              ),
                              child: Text(
                                l10n.recurringActiveCount(activeSeries.length),
                                style: AppTextStyles.xs.copyWith(
                                  color: AppColors.accentText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (series.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppTokens.space32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.repeat_rounded,
                                size: 52,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: AppTokens.space12),
                              Text(
                                l10n.recurringEmptyTitle,
                                style: AppTextStyles.baseSemiBold,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppTokens.space8),
                              Text(
                                l10n.recurringEmptySubtitle,
                                style: AppTextStyles.xs,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppTokens.space20),
                              PrimaryGradientButton(
                                label: l10n.recurringAddAction,
                                icon: Icons.add_rounded,
                                isCompact: true,
                                onPressed: () => _openFormDialog(
                                  context,
                                  currency: currency,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTokens.space20,
                        0,
                        AppTokens.space20,
                        AppTokens.space32,
                      ),
                      sliver: SliverList.separated(
                        itemCount: series.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppTokens.space12),
                        itemBuilder: (BuildContext context, int index) {
                          final RecurringExpenseEntity item = series[index];
                          final KestaCategoryMeta meta = kestaCategoryBySlug(
                            item.categorySlug,
                          );
                          final String categoryLabel = localizedCategoryLabel(
                            item.categorySlug,
                            l10n,
                          );
                          final String subtitle = item.isActive
                              ? l10n.recurringDayOfMonthSubtitle(
                                  item.dayOfMonth,
                                )
                              : l10n.recurringPausedSubtitle(item.dayOfMonth);

                          return StaggeredReveal(
                            index: index,
                            child: AnimatedOpacity(
                              duration: AppTokens.motionFast,
                              opacity: item.isActive ? 1.0 : 0.65,
                              child: Container(
                                padding: const EdgeInsets.all(
                                  AppTokens.space16,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: AppTokens.borderLg,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: meta.badgeColor.withValues(
                                              alpha: 0.14,
                                            ),
                                            borderRadius: AppTokens.borderMd,
                                          ),
                                          child: Icon(
                                            meta.icon,
                                            color: meta.badgeColor,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(
                                          width: AppTokens.space12,
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(
                                                item.merchantName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    AppTextStyles.baseSemiBold,
                                              ),
                                              const SizedBox(
                                                height: AppTokens.space4,
                                              ),
                                              Text(
                                                subtitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles.xs,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(
                                          width: AppTokens.space12,
                                        ),
                                        Text(
                                          formatCents(
                                            item.amountCents,
                                            currency: item.currency,
                                          ),
                                          style: AppTextStyles.amountAccent,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppTokens.space12),
                                    Row(
                                      children: <Widget>[
                                        Flexible(
                                          child: Wrap(
                                            spacing: AppTokens.space8,
                                            runSpacing: AppTokens.space4,
                                            children: <Widget>[
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: AppTokens.space8,
                                                  vertical: AppTokens.space4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      AppColors.surfaceElevated,
                                                  borderRadius:
                                                      AppTokens.borderPill,
                                                ),
                                                child: Text(
                                                  categoryLabel,
                                                  style: AppTextStyles.xs,
                                                ),
                                              ),
                                              if (item.isDeductible)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal:
                                                        AppTokens.space8,
                                                    vertical: AppTokens.space4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.accent
                                                        .withValues(
                                                      alpha: 0.14,
                                                    ),
                                                    borderRadius:
                                                        AppTokens.borderPill,
                                                  ),
                                                  child: Text(
                                                    l10n.recurringDeductibleLabel,
                                                    style: AppTextStyles.xs
                                                        .copyWith(
                                                      color:
                                                          AppColors.accentText,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: AppTokens.space8),
                                        TactilePress(
                                          pressedScale: 0.90,
                                          child: IconButton(
                                            tooltip: l10n.recurringEditTooltip(
                                              item.merchantName,
                                            ),
                                            onPressed: () => _openFormDialog(
                                              context,
                                              currency: currency,
                                              existing: item,
                                            ),
                                            icon: Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                              color: AppColors.accentText,
                                            ),
                                          ),
                                        ),
                                        Semantics(
                                          toggled: item.isActive,
                                          label: l10n.recurringToggleTooltip(
                                            item.merchantName,
                                          ),
                                          child: Switch(
                                            value: item.isActive,
                                            activeThumbColor:
                                                AppColors.accentText,
                                            onChanged: (bool val) {
                                              context
                                                  .read<TicketsCubit>()
                                                  .toggleRecurringSeriesActive(
                                                    item.seriesId,
                                                    val,
                                                  );
                                            },
                                          ),
                                        ),
                                      ],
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecurringExpenseFormDialog extends StatefulWidget {
  const _RecurringExpenseFormDialog({
    required this.currency,
    this.existing,
  });

  final String currency;
  final RecurringExpenseEntity? existing;

  @override
  State<_RecurringExpenseFormDialog> createState() =>
      _RecurringExpenseFormDialogState();
}

class _RecurringExpenseFormDialogState
    extends State<_RecurringExpenseFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _dayCtrl;

  late String _merchantName;
  late String _amountNormalized;
  late String _dayRaw;
  late String _categorySlug;
  late bool _isDeductible;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final RecurringExpenseEntity? existing = widget.existing;
    _merchantName = existing?.merchantName ?? '';
    _amountNormalized = existing != null
        ? (existing.amountCents / 100).toStringAsFixed(2)
        : '';
    _dayRaw = (existing?.dayOfMonth ?? DateTime.now().day).toString();
    _categorySlug = existing != null
        ? canonicalCategorySlug(existing.categorySlug)
        : 'services';
    _isDeductible = existing?.isDeductible ?? false;

    _nameCtrl = TextEditingController(text: _merchantName);
    _amountCtrl = TextEditingController(text: _amountNormalized);
    _dayCtrl = TextEditingController(text: _dayRaw);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _dayCtrl.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_errorText != null) {
      setState(() => _errorText = null);
    }
  }

  void _submit() {
    final AppLocalizations l10n = context.l10n;
    final String merchant = _merchantName.trim();
    if (merchant.isEmpty) {
      setState(() => _errorText = l10n.recurringErrNameEmpty);
      return;
    }

    final String normalizedAmount =
        _amountNormalized.trim().replaceAll(',', '.');
    final double? parsedAmount = double.tryParse(normalizedAmount);
    if (parsedAmount == null || parsedAmount <= 0) {
      setState(() => _errorText = l10n.recurringErrAmountInvalid);
      return;
    }

    final int? parsedDay = int.tryParse(_dayRaw.trim());
    if (parsedDay == null || parsedDay < 1 || parsedDay > 31) {
      setState(() => _errorText = l10n.recurringErrDayInvalid);
      return;
    }

    Navigator.of(context).pop<_RecurringFormResult>((
      merchantName: merchant,
      categorySlug: _categorySlug,
      amountCents: (parsedAmount * 100).round(),
      dayOfMonth: parsedDay,
      isDeductible: _isDeductible,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool isEditing = widget.existing != null;
    final String symbol = switch (widget.currency) {
      'USD' => r'$',
      'GBP' => '£',
      _ => '€',
    };

    final List<KestaDropdownOption<String>> categoryOptions = kestaCategories
        .map(
          (KestaCategoryMeta c) => KestaDropdownOption<String>(
            value: c.slug,
            label: localizedCategoryLabel(c.slug, l10n),
            icon: c.icon,
          ),
        )
        .toList();

    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        isEditing
            ? l10n.recurringEditDialogTitle
            : l10n.recurringCreateDialogTitle,
        style: AppTextStyles.baseSemiBold,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (isEditing) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(AppTokens.space12),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: AppTokens.borderSm,
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.accentText,
                      ),
                      const SizedBox(width: AppTokens.space8),
                      Expanded(
                        child: Text(
                          l10n.recurringEditNote,
                          style: AppTextStyles.xs.copyWith(
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
              ],
              DarkTextField(
                label: l10n.recurringNameLabel,
                hintText: l10n.recurringNameHint,
                controller: _nameCtrl,
                nestedInSurface: true,
                onChanged: (String val) {
                  _merchantName = val;
                  _clearError();
                },
              ),
              const SizedBox(height: AppTokens.space12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: DarkTextField(
                      label: l10n.recurringAmountLabel(symbol),
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      nestedInSurface: true,
                      onChanged: (String val) {
                        _amountNormalized = val.replaceAll(',', '.');
                        _clearError();
                      },
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    flex: 2,
                    child: DarkTextField(
                      label: l10n.recurringDayLabel,
                      controller: _dayCtrl,
                      keyboardType: TextInputType.number,
                      nestedInSurface: true,
                      onChanged: (String val) {
                        _dayRaw = val;
                        _clearError();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space12),
              KestaDropdownField<String>(
                label: l10n.reviewCategoryLabel,
                sheetTitle: l10n.reviewCategorySheetTitle,
                value: _categorySlug,
                options: categoryOptions,
                nestedInSurface: true,
                onChanged: (String slug) {
                  setState(() => _categorySlug = slug);
                  _clearError();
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
                      l10n.recurringDeductibleLabel,
                      style: AppTextStyles.smMedium,
                    ),
                    subtitle: Text(
                      l10n.recurringDeductibleSubtitle,
                      style: AppTextStyles.xs,
                    ),
                    value: _isDeductible,
                    onChanged: (bool val) {
                      setState(() => _isDeductible = val);
                    },
                  ),
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: AppTokens.space8),
                Text(
                  _errorText!,
                  style: AppTextStyles.xs.copyWith(color: AppColors.danger),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
