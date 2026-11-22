import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

/// S06 — Buscador y Filtros de Tickets
class SearchTicketsScreen extends StatefulWidget {
  const SearchTicketsScreen({super.key});

  @override
  State<SearchTicketsScreen> createState() => _SearchTicketsScreenState();
}

class _SearchTicketsScreenState extends State<SearchTicketsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openFilterSheet(BuildContext context) {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusLg),
        ),
      ),
      builder: (BuildContext ctx) {
        return Padding(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Filtrar por categoría',
                style: AppTextStyles.baseSemiBold,
              ),
              const SizedBox(height: AppTokens.space16),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: <Widget>[
                  ActionChip(
                    label: const Text('Todas'),
                    onPressed: () {
                      cubit.clearCategoryFilter();
                      Navigator.of(ctx).pop();
                    },
                  ),
                  ActionChip(
                    label: const Text('Supermercado'),
                    onPressed: () {
                      cubit.searchReceipts(
                        _searchController.text,
                        categorySlug: 'supermarket',
                      );
                      Navigator.of(ctx).pop();
                    },
                  ),
                  ActionChip(
                    label: const Text('Compras y Hogar'),
                    onPressed: () {
                      cubit.searchReceipts(
                        _searchController.text,
                        categorySlug: 'shopping',
                      );
                      Navigator.of(ctx).pop();
                    },
                  ),
                  ActionChip(
                    label: const Text('Restaurantes'),
                    onPressed: () {
                      cubit.searchReceipts(
                        _searchController.text,
                        categorySlug: 'restaurant',
                      );
                      Navigator.of(ctx).pop();
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTokens.maxContentWidth,
            ),
            child: BlocBuilder<TicketsCubit, TicketsState>(
              builder: (BuildContext context, TicketsState state) {
                return CustomScrollView(
                  slivers: <Widget>[
                    SliverPadding(
                      padding: const EdgeInsets.all(AppTokens.space16),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          children: <Widget>[
                            IconButton(
                              tooltip: 'Volver',
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.text,
                              ),
                              onPressed: () => context.pop(),
                            ),
                            Expanded(
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: AppTokens.borderPill,
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  autofocus: true,
                                  style: AppTextStyles.sm,
                                  onChanged: (String value) {
                                    context
                                        .read<TicketsCubit>()
                                        .searchReceipts(value);
                                  },
                                  decoration: InputDecoration(
                                    hintText: 'Comercio o producto (ej. Mercadona, Leche)',
                                    hintStyle: AppTextStyles.sm.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      color: AppColors.textMuted,
                                    ),
                                    suffixIcon: _searchController
                                            .text.isNotEmpty
                                        ? IconButton(
                                            tooltip: 'Limpiar búsqueda',
                                            icon: Icon(
                                              Icons.cancel_rounded,
                                              size: 18,
                                              color: AppColors.textMuted,
                                            ),
                                            onPressed: () {
                                              _searchController.clear();
                                              context
                                                  .read<TicketsCubit>()
                                                  .searchReceipts('');
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: AppTokens.space12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppTokens.space8),
                            Material(
                              color: AppColors.surface,
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: 'Filtrar por categoría',
                                onPressed: () => _openFilterSheet(context),
                                icon: Icon(
                                  Icons.tune_rounded,
                                  color: state.selectedCategoryFilter != null
                                      ? AppColors.accentText
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (state.searchResults.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Text(
                            'Sin coincidencias para tu búsqueda.',
                            style: AppTextStyles.xs,
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space20,
                        ),
                        sliver: SliverList.separated(
                          itemCount: state.searchResults.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppTokens.space12),
                          itemBuilder: (BuildContext context, int index) {
                            final ReceiptEntity r = state.searchResults[index];
                            return ReceiptSummaryCard(
                              merchantName: r.merchantName,
                              formattedDate: r.formattedDate,
                              formattedTotal: formatCents(
                                r.totalCents,
                                currency: r.currency,
                              ),
                              onTap: () {
                                context.read<TicketsCubit>().selectReceipt(
                                  r.id,
                                );
                                context.push('/tickets/${r.id}');
                              },
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}