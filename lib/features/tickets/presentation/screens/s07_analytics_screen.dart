import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';
import '../widgets/add_ticket_bottom_sheet.dart';

/// S07 — Estadísticas y Análisis de Gastos (Paridad Total con Kesta / SmartTickets)
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  static const List<String> _monthNamesFull = <String>[
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  void _showMonthPicker(BuildContext context, AnalyticsSummary summary) {
    if (summary.availableMonths.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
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
                  'Seleccionar Mes',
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
                      final String label =
                          '${_monthNamesFull[m.month - 1]} ${m.year}';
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
          AnalyticsPeriod.month =>
            '${_monthNamesFull[refDate.month - 1]} ${refDate.year}',
          AnalyticsPeriod.year => 'Año ${refDate.year}',
          AnalyticsPeriod.all => 'Histórico Completo',
        };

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
                    child: CustomScrollView(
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
                                    const SizedBox(width: 40),
                                    Text(
                                      'Estadísticas',
                                      style: AppTextStyles.baseSemiBold,
                                    ),
                                    IconButton(
                                      tooltip: 'Configurar presupuestos',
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
                                  labels: const <String>[
                                    'Mes',
                                    'Año',
                                    'Todo',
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
                                          tooltip: 'Mes anterior',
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
                                                      child: Text(
                                                        monthYearTitle,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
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
                                          tooltip: 'Mes siguiente',
                                          onPressed: () => context
                                              .read<TicketsCubit>()
                                              .nextAnalyticsMonth(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppTokens.space16),
                                ],

                                KpiSummaryCard(
                                  ticketCount:
                                      '${summary?.ticketCount ?? 0}',
                                  totalSpent: formatCents(
                                    summary?.totalSpentCents ?? 0,
                                  ),
                                  averageSpent: formatCents(
                                    summary?.averageTicketCents ?? 0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // If no data in this period, show friendly state with quick actions
                        if (!hasData)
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
                                      'Sin gastos registrados en $monthYearTitle',
                                      style: AppTextStyles.baseSemiBold,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: AppTokens.space8),
                                    Text(
                                      summary?.availableMonths.isNotEmpty == true
                                          ? 'Tienes tickets registrados en otros períodos.'
                                          : 'Escanea tickets para ver aquí tu resumen financiero detallado.',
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
                                            label: const Text(
                                              'Ver histórico completo',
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
                                              'Ir a ${_monthNamesFull[summary.availableMonths.first.month - 1]} ${summary.availableMonths.first.year}',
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
                                    'Tiendas',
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
                                                    'Tienda más visitada',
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
                                                '${summary.mostVisitedStoreCount} ${summary.mostVisitedStoreCount == 1 ? "ticket" : "tickets"}',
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
                                                    'Tienda con mayor gasto',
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
                                    'Gastos por mes',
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
                                                    formatCents(pt.totalCents),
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
                                    'Distribución por categoría',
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
                                                          c.categoryName,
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
                                                            c.totalCents),
                                                        style: AppTextStyles
                                                            .amountAccent,
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(
                                                    height: AppTokens.space8,
                                                  ),
                                                  ClipRRect(
                                                    borderRadius:
                                                        AppTokens.borderPill,
                                                    child:
                                                        LinearProgressIndicator(
                                                      value: c.shareRatio,
                                                      minHeight: 6,
                                                      backgroundColor: AppColors
                                                          .surfaceElevated,
                                                      color: AppColors.accent,
                                                    ),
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