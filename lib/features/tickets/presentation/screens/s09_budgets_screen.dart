import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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

/// S09 — Presupuestos y Alertas de Gasto
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _openEditLimitDialog(
    BuildContext context,
    BudgetEntity budget,
    String currency,
  ) async {
    final int? newCents = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => _EditBudgetLimitDialog(
        budget: budget,
        currency: currency,
      ),
    );
    if (newCents != null && newCents > 0 && context.mounted) {
      await context.read<TicketsCubit>().updateBudgetLimit(
        categorySlug: budget.categorySlug,
        monthlyLimitCents: newCents,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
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
        title: Text(l10n.budgetsTitle),
      ),
      body: BlocBuilder<TicketsCubit, TicketsState>(
        builder: (BuildContext context, TicketsState state) {
          final String currency = state.user.defaultCurrency;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: CustomScrollView(
                slivers: <Widget>[
                  if (state.status == TicketsStatus.loading &&
                      state.budgets.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.all(AppTokens.space20),
                      sliver: SliverToBoxAdapter(
                        child: BudgetSkeletonList(),
                      ),
                    )
                  else if (state.budgets.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppTokens.space32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 52,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: AppTokens.space12),
                              Text(
                                l10n.budgetsEmptyTitle,
                                style: AppTextStyles.baseSemiBold,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppTokens.space8),
                              Text(
                                l10n.budgetsEmptySubtitle,
                                style: AppTextStyles.xs,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.all(AppTokens.space20),
                      sliver: SliverList.separated(
                        itemCount: state.budgets.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppTokens.space16),
                        itemBuilder: (BuildContext context, int index) {
                          final BudgetEntity b = state.budgets[index];
                          final String categoryLabel = localizedCategoryLabel(
                            b.categorySlug,
                            l10n,
                          );
                          final Color statusColor = b.isOverBudget
                              ? AppColors.danger
                              : (b.isWarning
                                    ? AppColors.warning
                                    : AppColors.success);
                          return StaggeredReveal(
                            index: index,
                            child: Container(
                              padding: const EdgeInsets.all(AppTokens.space20),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: AppTokens.borderLg,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: (b.categorySlug == 'global'
                                                  ? AppColors.accent
                                                  : kestaCategoryBySlug(
                                                          b.categorySlug)
                                                      .badgeColor)
                                              .withValues(alpha: 0.14),
                                          borderRadius: AppTokens.borderSm,
                                        ),
                                        child: Icon(
                                          b.categorySlug == 'global'
                                              ? Icons
                                                  .account_balance_wallet_rounded
                                              : kestaCategoryBySlug(
                                                      b.categorySlug)
                                                  .icon,
                                          size: 18,
                                          color: b.categorySlug == 'global'
                                              ? AppColors.accentText
                                              : kestaCategoryBySlug(
                                                      b.categorySlug)
                                                  .badgeColor,
                                        ),
                                      ),
                                      const SizedBox(width: AppTokens.space12),
                                      Expanded(
                                        child: Text(
                                          categoryLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.baseSemiBold,
                                        ),
                                      ),
                                      TactilePress(
                                        pressedScale: 0.90,
                                        child: IconButton(
                                          tooltip: l10n.budgetsEditTooltip(
                                            categoryLabel,
                                          ),
                                          onPressed: () =>
                                              _openEditLimitDialog(
                                                context,
                                                b,
                                                currency,
                                              ),
                                          icon: Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                            color: AppColors.accentText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppTokens.space8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          l10n.budgetsSpentOfLimit(
                                            formatCents(
                                              b.currentSpentCents,
                                              currency: currency,
                                            ),
                                            formatCents(
                                              b.monthlyLimitCents,
                                              currency: currency,
                                            ),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.sm,
                                        ),
                                      ),
                                      const SizedBox(width: AppTokens.space8),
                                      Text(
                                        '${(b.progressRatio * 100).round()}%',
                                        style: AppTextStyles.xs.copyWith(
                                          color: statusColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppTokens.space12),
                                  AnimatedProgressBar(
                                    value: b.progressRatio.clamp(0.0, 1.0),
                                    color: statusColor,
                                    height: 8,
                                  ),
                                  if (b.isWarning || b.isOverBudget) ...<Widget>[
                                    const SizedBox(height: AppTokens.space8),
                                    Text(
                                      b.isOverBudget
                                          ? l10n.budgetsOverBudget
                                          : l10n.budgetsNearLimit,
                                      style: AppTextStyles.xs.copyWith(
                                        color: statusColor,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EditBudgetLimitDialog extends StatefulWidget {
  const _EditBudgetLimitDialog({
    required this.budget,
    required this.currency,
  });

  final BudgetEntity budget;
  final String currency;

  @override
  State<_EditBudgetLimitDialog> createState() => _EditBudgetLimitDialogState();
}

class _EditBudgetLimitDialogState extends State<_EditBudgetLimitDialog> {
  late final TextEditingController _ctrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: (widget.budget.monthlyLimitCents / 100).toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final String normalized = _ctrl.text.trim().replaceAll(',', '.');
    final double? parsed = double.tryParse(normalized);
    if (parsed == null || parsed <= 0) {
      setState(() {
        _errorText = context.l10n.budgetsLimitInvalidError;
      });
      return;
    }
    Navigator.of(context).pop((parsed * 100).round());
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String categoryLabel = localizedCategoryLabel(
      widget.budget.categorySlug,
      l10n,
    );
    final String symbol = switch (widget.currency) {
      'USD' => r'$',
      'GBP' => '£',
      _ => '€',
    };
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        l10n.budgetsEditDialogTitle(categoryLabel),
        style: AppTextStyles.baseSemiBold,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DarkTextField(
            label: l10n.budgetsLimitInputLabel(symbol),
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            nestedInSurface: true,
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              }
            },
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