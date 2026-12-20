import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_loading_widgets.dart';
import '../../../../core/widgets/kesta_motion.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';
import '../widgets/add_ticket_bottom_sheet.dart';

/// S07 — Estadísticas y Análisis de Gastos (Paridad Total con Kesta / SmartTickets)
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  static const List<String> _monthNamesEs = <String>[
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  static const List<String> _monthNamesEn = <String>[
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static List<String> _monthNames(AppLocalizations l10n) =>
      l10n.localeName.toLowerCase().startsWith('en')
          ? _monthNamesEn
          : _monthNamesEs;

  void _showMonthPicker(BuildContext context, AnalyticsSummary summary) {
    if (summary.availableMonths.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        final AppLocalizations l10n = ctx.l10n;
        final List<String> months = _monthNames(l10n);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space20,
              vertical: AppTokens.space16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.analyticsSelectMonthTitle,
                  style: AppTextStyles.baseSemiBold,
                ),
                const SizedBox(height: AppTokens.space12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: summary.availableMonths.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: AppColors.border,
                    ),
                    itemBuilder: (BuildContext _, int idx) {
                      final DateTime m = summary.availableMonths[idx];
                      final bool isSelected = summary.referenceDate != null &&
                          summary.referenceDate!.year == m.year &&
                          summary.referenceDate!.month == m.month;
                      final String label = '${months[m.month - 1]} ${m.year}';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          label,
                          style: isSelected
                              ? AppTextStyles.baseSemiBold.copyWith(
                                  color: AppColors.accentText,
                                )
                              : AppTextStyles.base,
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.accentText,
                              )
                            : null,
                        onTap: () {
                          Navigator.of(ctx).pop();
                          context
                              .read<TicketsCubit>()
                              .selectAnalyticsMonth(m);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
    final List<String> months = _monthNames(l10n);
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (BuildContext context, TicketsState state) {
        final AnalyticsSummary? summary = state.analyticsSummary;
        final int periodIdx = switch (state.selectedPeriod) {
          AnalyticsPeriod.month => 0,
          AnalyticsPeriod.year => 1,
          AnalyticsPeriod.all => 2,
        };

        final DateTime refDate = summary?.referenceDate ?? DateTime.now();
        final String monthYearTitle = switch (state.selectedPeriod) {
          AnalyticsPeriod.month => '${months[refDate.month - 1]} ${refDate.year}',
          AnalyticsPeriod.year => l10n.analyticsYearLabel(refDate.year),
          AnalyticsPeriod.all => l10n.analyticsFullHistory,
        };

        final bool isInitialLoading =
            state.status == TicketsStatus.loading && summary == null;
        final bool hasData = summary != null && summary.ticketCount > 0;

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: <Widget>[
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppTokens.maxContentWidth,
                    ),
                    child: RefreshIndicator(
                      color: AppColors.accentText,
                      backgroundColor: AppColors.surface,
                      onRefresh: () =>
                          context.read<TicketsCubit>().syncWithCloud(),
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: <Widget>[
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppTokens.space20,
                            AppTokens.space16,
                            AppTokens.space20,
                            AppTokens.space16,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              children: <Widget>[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    IconButton(
                                      tooltip: l10n.recurringTooltip,
                                      onPressed: () =>
                                          context.push('/recurring'),
                                      icon: Icon(
                                        Icons.repeat_rounded,
                                        color: AppColors.accentText,
                                      ),
                                    ),
                                    Text(
                                      l10n.analyticsTitle,
                                      style: AppTextStyles.baseSemiBold,
                                    ),
                                    IconButton(
                                      tooltip: l10n.analyticsBudgetsTooltip,
                                      onPressed: () =>
                                          context.push('/budgets'),
                                      icon: Icon(
                                        Icons.account_balance_wallet_outlined,
                                        color: AppColors.accentText,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppTokens.space12),
                                SegmentedPeriodSelector(
                                  labels: <String>[
                                    l10n.analyticsPeriodMonth,
                                    l10n.analyticsPeriodYear,
                                    l10n.analyticsPeriodAll,
                                  ],
                                  selectedIndex: periodIdx,
                                  onChanged: (int index) {
                                    final AnalyticsPeriod next = switch (index) {
                                      0 => AnalyticsPeriod.month,
                                      1 => AnalyticsPeriod.year,
                                      _ => AnalyticsPeriod.all,
                                    };
                                    context
                                        .read<TicketsCubit>()
                                        .changeAnalyticsPeriod(next);
                                  },
                                ),
                                const SizedBox(height: AppTokens.space16),

                                // Month navigation banner (active in Month view)
                                if (state.selectedPeriod ==
                                    AnalyticsPeriod.month) ...<Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppTokens.space8,
                                      vertical: AppTokens.space4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: AppTokens.borderPill,
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: <Widget>[
                                        IconButton(
                                          icon: Icon(
                                            Icons.chevron_left_rounded,
                                            color: AppColors.text,
                                            size: 22,
                                          ),
                                          tooltip: l10n.actionPrevious,
                                          onPressed: () => context
                                              .read<TicketsCubit>()
                                              .previousAnalyticsMonth(),
                                        ),
                                        Expanded(
                                          child: Center(
                                            child: InkWell(
                                              borderRadius: AppTokens.borderPill,
                                              onTap: summary != null &&
                                                      summary.availableMonths.isNotEmpty
                                                  ? () => _showMonthPicker(
                                                        context,
                                                        summary,
                                                      )
                                                  : null,
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: AppTokens.space8,
                                                  vertical: AppTokens.space8,
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: <Widget>[
                                                    Icon(
                                                      Icons.calendar_month_rounded,
                                                      size: 16,
                                                      color: AppColors.accentText,
                                                    ),
                                                    const SizedBox(
                                                      width: AppTokens.space4,
                                                    ),
                                                    Flexible(
                                                      child: AnimatedMetricText(
                                                        monthYearTitle,
                                                        style: AppTextStyles
                                                            .smMedium
                                                            .copyWith(
                                                          color: AppColors.text,
                                                        ),
                                                      ),
                                                    ),
                                                    if (summary != null &&
                                                        summary.availableMonths
                                                                .length >
                                                            1) ...<Widget>[
                                                      const SizedBox(
                                                        width: AppTokens.space4,
                                                      ),
                                                      Icon(
                                                        Icons
                                                            .arrow_drop_down_rounded,
                                                        color: AppColors.textMuted,
                                                        size: 18,
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(
                                            Icons.chevron_right_rounded,
                                            color: AppColors.text,
                                            size: 22,
                                          ),
                                          tooltip: l10n.actionNext,
                                          onPressed: () => context
                                              .read<TicketsCubit>()
                                              .nextAnalyticsMonth(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppTokens.space16),
                                ],

                                if (!isInitialLoading) ...<Widget>[
                                  StaggeredReveal(
                                    index: 0,
                                    child: KpiSummaryCard(
                                      ticketCount:
                                          '${summary?.ticketCount ?? 0}',
                                      totalSpent: formatCents(
                                        summary?.totalSpentCents ?? 0,
                                        currency: state.user.defaultCurrency,
                                      ),
                                      averageSpent: formatCents(
                                        summary?.averageTicketCents ?? 0,
                                        currency: state.user.defaultCurrency,
                                      ),
                                    ),
                                  ),
                                  if (state.recurringSeries.any(
                                    (RecurringExpenseEntity s) => s.isActive,
                                  )) ...<Widget>[
                                    const SizedBox(height: AppTokens.space12),
                                    _RecurringAnalyticsCard(
                                      activeSeries: state.recurringSeries
                                          .where(
                                            (RecurringExpenseEntity s) =>
                                                s.isActive,
                                          )
                                          .toList(),
                                      currency: state.user.defaultCurrency,
                                      onTap: () => context.push('/recurring'),
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ),

                        // Initial loading skeleton
                        if (isInitialLoading)
                          const SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppTokens.space20,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: AnalyticsSkeletonView(),
                            ),
                          )
                        // If no data in this period, show friendly state with quick actions
                        else if (!hasData)
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space20,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Container(
                                padding: const EdgeInsets.all(
                                  AppTokens.space24,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: AppTokens.borderLg,
                                ),
                                child: Column(
                                  children: <Widget>[
                                    Icon(
                                      Icons.receipt_long_outlined,
                                      size: 48,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(height: AppTokens.space12),
                                    Text(
                                      l10n.analyticsEmptyTitle,
                                      style: AppTextStyles.baseSemiBold,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: AppTokens.space8),
                                    Text(
                                      l10n.analyticsEmptySubtitle,
                                      style: AppTextStyles.xs,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: AppTokens.space16),
                                    Wrap(
                                      spacing: AppTokens.space8,
                                      runSpacing: AppTokens.space8,
                                      alignment: WrapAlignment.center,
                                      children: <Widget>[
                                        if (state.selectedPeriod !=
                                            AnalyticsPeriod.all)
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  AppColors.accentText,
                                              side: BorderSide(
                                                color: AppColors.border,
                                              ),
                                            ),
                                            onPressed: () => context
                                                .read<TicketsCubit>()
                                                .changeAnalyticsPeriod(
                                                  AnalyticsPeriod.all,
                                                ),
                                            icon: const Icon(
                                              Icons.all_inclusive_rounded,
                                              size: 16,
                                            ),
                                            label: Text(
                                              l10n.analyticsFullHistory,
                                            ),
                                          ),
                                        if (summary != null &&
                                            summary.availableMonths.isNotEmpty &&
                                            state.selectedPeriod ==
                                                AnalyticsPeriod.month)
                                          FilledButton.tonalIcon(
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.surfaceElevated,
                                              foregroundColor:
                                                  AppColors.accentText,
                                            ),
                                            onPressed: () {
                                              final DateTime latest =
                                                  summary.availableMonths.first;
                                              context
                                                  .read<TicketsCubit>()
                                                  .selectAnalyticsMonth(latest);
                                            },
                                            icon: const Icon(
                                              Icons
                                                  .history_toggle_off_rounded,
                                              size: 16,
                                            ),
                                            label: Text(
                                              '${months[summary.availableMonths.first.month - 1]} ${summary.availableMonths.first.year}',
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space20,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    l10n.analyticsStoresHeader,
                                    style: AppTextStyles.baseSemiBold,
                                  ),
                                  const SizedBox(height: AppTokens.space12),
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppTokens.space20,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: AppTokens.borderLg,
                                    ),
                                    child: Column(
                                      children: <Widget>[
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: <Widget>[
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  Text(
                                                    l10n.analyticsMostVisited,
                                                    style: AppTextStyles.xs,
                                                  ),
                                                  const SizedBox(
                                                    height: AppTokens.space4,
                                                  ),
                                                  Text(
                                                    summary.mostVisitedStoreName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppTextStyles
                                                        .baseSemiBold,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppTokens.space8,
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: AppTokens.space12,
                                                vertical: AppTokens.space4,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    AppColors.surfaceElevated,
                                                borderRadius:
                                                    AppTokens.borderPill,
                                              ),
                                              child: Text(
                                                l10n.analyticsVisitsCount(
                                                  summary.mostVisitedStoreCount,
                                                ),
                                                style: AppTextStyles.smMedium
                                                    .copyWith(
                                                  color: AppColors.accentText,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: AppTokens.space16,
                                          ),
                                          child: Divider(
                                            height: 1,
                                            color: AppColors.border,
                                          ),
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: <Widget>[
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  Text(
                                                    l10n.analyticsMostExpensive,
                                                    style: AppTextStyles.xs,
                                                  ),
                                                  const SizedBox(
                                                    height: AppTokens.space4,
                                                  ),
                                                  Text(
                                                    summary.mostExpensiveStoreName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppTextStyles
                                                        .baseSemiBold,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppTokens.space8,
                                            ),
                                            Text(
                                              formatCents(
                                                summary.mostExpensiveStoreCents,
                                                currency:
                                                    state.user.defaultCurrency,
                                              ),
                                              style:
                                                  AppTextStyles.amountAccent,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppTokens.space24),
                                  Text(
                                    l10n.analyticsByMonthHeader,
                                    style: AppTextStyles.baseSemiBold,
                                  ),
                                  const SizedBox(height: AppTokens.space12),
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppTokens.space20,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: AppTokens.borderLg,
                                    ),
                                    child: Column(
                                      children: summary.monthlySeries
                                          .map(
                                            (MonthlySpendPoint pt) => Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: AppTokens.space8,
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: <Widget>[
                                                  Text(
                                                    pt.label,
                                                    style: AppTextStyles.base,
                                                  ),
                                                  Text(
                                                    formatCents(
                                                      pt.totalCents,
                                                      currency: state
                                                          .user
                                                          .defaultCurrency,
                                                    ),
                                                    style: AppTextStyles
                                                        .amountAccent,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                                  const SizedBox(height: AppTokens.space24),
                                  Text(
                                    l10n.analyticsByCategoryHeader,
                                    style: AppTextStyles.baseSemiBold,
                                  ),
                                  const SizedBox(height: AppTokens.space12),
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppTokens.space20,
                                    ),
                                    margin: const EdgeInsets.only(bottom: 120),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: AppTokens.borderLg,
                                    ),
                                    child: Column(
                                      children: summary.categorySeries
                                          .map(
                                            (CategorySpendPoint c) => Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: AppTokens.space8,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: <Widget>[
                                                      Expanded(
                                                        child: Text(
                                                          c.categorySlug
                                                                  .isNotEmpty
                                                              ? localizedCategoryLabel(
                                                                  c.categorySlug,
                                                                  l10n,
                                                                )
                                                              : c.categoryName,
                                                          maxLines: 1,
                                                          overflow:
                                                              TextOverflow
                                                                  .ellipsis,
                                                          style:
                                                              AppTextStyles.sm,
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        width:
                                                            AppTokens.space8,
                                                      ),
                                                      Text(
                                                        formatCents(
                                                          c.totalCents,
                                                          currency: state
                                                              .user
                                                              .defaultCurrency,
                                                        ),
                                                        style: AppTextStyles
                                                            .amountAccent,
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(
                                                    height: AppTokens.space8,
                                                  ),
                                                  AnimatedProgressBar(
                                                    value: c.shareRatio,
                                                    color: AppColors.accent,
                                                    height: 7,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: AppTokens.space20,
                  child: FloatingBottomDock(
                    selectedIndex: 1,
                    onTabSelected: (int idx) {
                      if (idx == 0) {
                        context.go('/');
                      }
                    },
                    onScanPressed: () => showAddTicketModal(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RecurringAnalyticsCard extends StatelessWidget {
  const _RecurringAnalyticsCard({
    required this.activeSeries,
    required this.currency,
    required this.onTap,
  });

  final List<RecurringExpenseEntity> activeSeries;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final int monthlyTotalCents = activeSeries.fold<int>(
      0,
      (int sum, RecurringExpenseEntity s) => sum + s.amountCents,
    );
    return TactilePress(
      pressedScale: 0.98,
      child: Material(
        color: AppColors.surface,
        borderRadius: AppTokens.borderLg,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: AppTokens.space12,
            ),
            decoration: BoxDecoration(
              borderRadius: AppTokens.borderLg,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.14),
                    borderRadius: AppTokens.borderSm,
                  ),
                  child: Icon(
                    Icons.repeat_rounded,
                    size: 18,
                    color: AppColors.accentText,
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.recurringMonthlyTotalLabel,
                        style: AppTextStyles.smMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.recurringActiveCount(activeSeries.length),
                        style: AppTextStyles.xs,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Text(
                  formatCents(monthlyTotalCents, currency: currency),
                  style: AppTextStyles.amountAccent,
                ),
                const SizedBox(width: AppTokens.space4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}