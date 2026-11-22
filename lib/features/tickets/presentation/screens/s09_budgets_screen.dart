import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_motion.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

/// S09 — Presupuestos y Alertas de Gasto
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _openEditLimitDialog(
    BuildContext context,
    BudgetEntity budget,
  ) async {
    final TextEditingController ctrl = TextEditingController(
      text: (budget.monthlyLimitCents / 100).toStringAsFixed(0),
    );
    final int? newCents = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Límite: ${budget.categoryLabel}',
          style: AppTextStyles.baseSemiBold,
        ),
        content: DarkTextField(
          label: 'Importe máximo mensual (€)',
          controller: ctrl,
          keyboardType: TextInputType.number,
          nestedInSurface: true,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final double parsed = double.tryParse(ctrl.text) ?? 0;
              Navigator.of(ctx).pop((parsed * 100).round());
            },
            child: const Text('Guardar'),
          ),
        ],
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
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.accentText),
          onPressed: () => context.pop(),
        ),
        title: const Text('Presupuestos y Alertas'),
      ),
      body: BlocBuilder<TicketsCubit, TicketsState>(
        builder: (BuildContext context, TicketsState state) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    sliver: SliverList.separated(
                      itemCount: state.budgets.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTokens.space16),
                      itemBuilder: (BuildContext context, int index) {
                        final BudgetEntity b = state.budgets[index];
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
                                    Expanded(
                                      child: Text(
                                        b.categoryLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.baseSemiBold,
                                      ),
                                    ),
                                    TactilePress(
                                      pressedScale: 0.90,
                                      child: IconButton(
                                        tooltip:
                                            'Editar límite de ${b.categoryLabel}',
                                        onPressed: () =>
                                            _openEditLimitDialog(context, b),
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
                                        'Gastado: ${formatCents(b.currentSpentCents)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.sm,
                                      ),
                                    ),
                                    const SizedBox(width: AppTokens.space8),
                                    Text(
                                      'Máx: ${formatCents(b.monthlyLimitCents)}',
                                      style: AppTextStyles.xs,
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
                                        ? 'Has superado el límite mensual establecido.'
                                        : 'Atención: has superado el ${b.alertThresholdPercent}% del presupuesto.',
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