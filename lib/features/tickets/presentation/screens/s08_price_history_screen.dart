import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

/// S08 — Historial y Comparador de Precios por Producto
class PriceHistoryScreen extends StatefulWidget {
  const PriceHistoryScreen({required this.normalizedName, super.key});

  final String normalizedName;

  @override
  State<PriceHistoryScreen> createState() => _PriceHistoryScreenState();
}

class _PriceHistoryScreenState extends State<PriceHistoryScreen> {
  bool _isLoading = false;
  bool _loadAttempted = false;

  @override
  void initState() {
    super.initState();
    _ensureLoaded();
  }

  Future<void> _ensureLoaded() async {
    final String name = normalizeProductName(widget.normalizedName);
    if (name.isEmpty) {
      _loadAttempted = true;
      return;
    }
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final ProductPriceHistory? existing = cubit.state.activePriceHistory;
    if (existing != null &&
        normalizeProductName(existing.normalizedName) == name) {
      _loadAttempted = true;
      return;
    }
    setState(() => _isLoading = true);
    await cubit.loadProductPriceHistory(name);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadAttempted = true;
    });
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
        title: Text(l10n.priceHistoryTitle),
      ),
      body: BlocBuilder<TicketsCubit, TicketsState>(
        builder: (BuildContext context, TicketsState state) {
          final String currency = state.user.defaultCurrency;
          final ProductPriceHistory? history = state.activePriceHistory;
          final String targetKey = normalizeProductName(widget.normalizedName);
          final bool matchesTarget = history != null &&
              (targetKey.isEmpty ||
                  normalizeProductName(history.normalizedName) == targetKey);

          if (_isLoading && !matchesTarget) {
            return Center(
              child: CircularProgressIndicator(color: AppColors.accentText),
            );
          }

          if (!matchesTarget ||
              history.observations.isEmpty && _loadAttempted && state.errorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.price_change_outlined,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    Text(
                      localizedFailureMessage(
                        state.failure,
                        l10n,
                        fallback: state.errorMessage ?? l10n.priceHistoryEmpty,
                      ),
                      style: AppTextStyles.sm,
                      textAlign: TextAlign.center,
                    ),
                    if (widget.normalizedName.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppTokens.space16),
                      TextButton.icon(
                        onPressed: _ensureLoaded,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(l10n.actionRetry),
                      ),
                    ],
                  ],
                ),
              ),
            );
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
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: AppTokens.borderLg,
                        child: Padding(
                          padding: const EdgeInsets.all(AppTokens.space20),
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(history.canonicalTitle, style: AppTextStyles.lg),
                            const SizedBox(height: AppTokens.space16),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: _PriceMetricColumn(
                                    label: l10n.priceHistoryMin,
                                    value: formatCents(
                                      history.lowestPriceCents,
                                      currency: currency,
                                    ),
                                    valueColor: AppColors.success,
                                  ),
                                ),
                                Expanded(
                                  child: _PriceMetricColumn(
                                    label: l10n.priceHistoryLast,
                                    value: formatCents(
                                      history.lastPriceCents,
                                      currency: currency,
                                    ),
                                    valueColor: AppColors.accentText,
                                  ),
                                ),
                                Expanded(
                                  child: _PriceMetricColumn(
                                    label: l10n.priceHistoryMax,
                                    value: formatCents(
                                      history.highestPriceCents,
                                      currency: currency,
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
                                l10n.priceHistoryAlertTitle,
                                style: AppTextStyles.smMedium,
                              ),
                              subtitle: Text(
                                l10n.priceHistoryAlertSubtitle,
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
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: AppTokens.space20),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        l10n.priceHistoryByStoreHeader,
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
                                        l10n.priceHistoryMin,
                                        style: AppTextStyles.xs.copyWith(
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    formatCents(
                                      obs.unitPriceCents,
                                      currency: currency,
                                    ),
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