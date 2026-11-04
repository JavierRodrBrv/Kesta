import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

/// S08 — Historial y Comparador de Precios por Producto
class PriceHistoryScreen extends StatelessWidget {
  const PriceHistoryScreen({required this.normalizedName, super.key});

  final String normalizedName;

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
        title: const Text('Comparador de Precios'),
      ),
      body: BlocBuilder<TicketsCubit, TicketsState>(
        builder: (BuildContext context, TicketsState state) {
          final ProductPriceHistory? history = state.activePriceHistory;
          if (history == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(AppTokens.space20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppTokens.borderLg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(history.canonicalTitle, style: AppTextStyles.lg),
                            const SizedBox(height: AppTokens.space16),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: _PriceMetricColumn(
                                    label: 'Mínimo',
                                    value: formatCents(
                                      history.lowestPriceCents,
                                    ),
                                    valueColor: AppColors.success,
                                  ),
                                ),
                                Expanded(
                                  child: _PriceMetricColumn(
                                    label: 'Último',
                                    value: formatCents(history.lastPriceCents),
                                    valueColor: AppColors.accentText,
                                  ),
                                ),
                                Expanded(
                                  child: _PriceMetricColumn(
                                    label: 'Máximo',
                                    value: formatCents(
                                      history.highestPriceCents,
                                    ),
                                    valueColor: AppColors.warning,
                                  ),
                                ),
                              ],
                            ),
                            Divider(
                              height: AppTokens.space32,
                              color: AppColors.border,
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: AppColors.accentText,
                              title: Text(
                                'Aviso de bajada de precio',
                                style: AppTextStyles.smMedium,
                              ),
                              subtitle: Text(
                                'Notificar cuando cueste menos en cualquier tienda',
                                style: AppTextStyles.xs,
                              ),
                              value: history.alertEnabled,
                              onChanged: (_) {
                                context
                                    .read<TicketsCubit>()
                                    .togglePriceDropAlert(
                                      history.normalizedName,
                                    );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: AppTokens.space20),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'Registro por establecimiento',
                        style: AppTextStyles.baseSemiBold,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    sliver: SliverList.separated(
                      itemCount: history.observations.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTokens.space12),
                      itemBuilder: (BuildContext context, int index) {
                        final StorePriceComparison obs =
                            history.observations[index];
                        final bool isLowest =
                            obs.unitPriceCents == history.lowestPriceCents;
                        return Container(
                          padding: const EdgeInsets.all(AppTokens.space16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppTokens.borderMd,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      obs.storeName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.baseSemiBold,
                                    ),
                                    const SizedBox(height: AppTokens.space4),
                                    Text(
                                      '${obs.purchaseDate.day}/${obs.purchaseDate.month}/${obs.purchaseDate.year}',
                                      style: AppTextStyles.xs,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppTokens.space8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  if (isLowest)
                                    Container(
                                      margin: const EdgeInsets.only(
                                        right: AppTokens.space8,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTokens.space8,
                                        vertical: AppTokens.space4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceElevated,
                                        borderRadius: AppTokens.borderPill,
                                      ),
                                      child: Text(
                                        'Min',
                                        style: AppTextStyles.xs.copyWith(
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    formatCents(obs.unitPriceCents),
                                    style: AppTextStyles.amountAccent,
                                  ),
                                ],
                              ),
                            ],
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

class _PriceMetricColumn extends StatelessWidget {
  const _PriceMetricColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.xs),
        const SizedBox(height: AppTokens.space4),
        Text(
          value,
          style: AppTextStyles.baseSemiBold.copyWith(color: valueColor),
        ),
      ],
    );
  }
}