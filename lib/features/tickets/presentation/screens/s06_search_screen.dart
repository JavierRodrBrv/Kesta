import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/kesta_categories.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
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
  void initState() {
    super.initState();
    _searchController.text = context.read<TicketsCubit>().state.searchQuery;
  }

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
        final AppLocalizations l10n = ctx.l10n;
        return Padding(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.searchFilterTitle,
                style: AppTextStyles.baseSemiBold,
              ),
              const SizedBox(height: AppTokens.space16),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: <Widget>[
                  ActionChip(
                    avatar: const Icon(Icons.grid_view_rounded, size: 16),
                    label: Text(l10n.catAllFem),
                    onPressed: () {
                      cubit.clearCategoryFilter();
                      Navigator.of(ctx).pop();
                    },
                  ),
                  ...kestaCategories.map(
                    (KestaCategoryMeta cat) => ActionChip(
                      avatar: Icon(cat.icon, size: 16),
                      label: Text(localizedCategoryLabel(cat.slug, l10n)),
                      onPressed: () {
                        cubit.searchReceipts(
                          _searchController.text,
                          categorySlug: cat.slug,
                        );
                        Navigator.of(ctx).pop();
                      },
                    ),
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
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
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
                              tooltip: l10n.actionBack,
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.text,
                              ),
                              onPressed: () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go('/');
                                }
                              },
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
                                    setState(() {});
                                    context
                                        .read<TicketsCubit>()
                                        .searchReceipts(value);
                                  },
                                  decoration: InputDecoration(
                                    hintText: l10n.searchHint,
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
                                            tooltip: l10n.searchClearFilter,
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
                                tooltip: l10n.searchFilterTooltip,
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
                          child: Padding(
                            padding: const EdgeInsets.all(AppTokens.space24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  l10n.searchEmptyTitle,
                                  style: AppTextStyles.baseSemiBold,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppTokens.space8),
                                Text(
                                  l10n.searchEmptySubtitle,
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
                              formattedDate: r.formattedDateForLocale(
                                l10n.localeName,
                              ),
                              categorySlug: r.categorySlug,
                              categoryName: localizedCategoryLabel(
                                r.categorySlug,
                                l10n,
                              ),
                              itemCount: r.items.length,
                              paymentMethod: r.paymentMethod,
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