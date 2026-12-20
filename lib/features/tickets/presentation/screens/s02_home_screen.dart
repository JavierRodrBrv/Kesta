import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/kesta_categories.dart';
import '../../../../core/widgets/kesta_motion.dart';
import '../../../../core/widgets/kesta_loading_widgets.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../updates/data/repositories/github_app_update_repository.dart';
import '../../../updates/domain/entities/app_update_info.dart';
import '../../../updates/presentation/widgets/app_update_dialog.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';
import '../widgets/add_ticket_bottom_sheet.dart';

/// S02 — Inicio / Mis Tickets (Home Screen with Slivers, Category Filters & FloatingBottomDock)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static bool _checkedUpdatesThisSession = false;

  String? _selectedCategorySlug;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdatesIfNeeded();
    });
  }

  Future<void> _checkForUpdatesIfNeeded() async {
    if (!mounted) return;
    if (kIsWeb || _checkedUpdatesThisSession) return;
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return;
    }
    if (context.read<TicketsCubit>().state.isOfflineSimulated) return;

    _checkedUpdatesThisSession = true;
    final GithubAppUpdateRepository repo = GithubAppUpdateRepository();
    final Either<Failure, AppUpdateInfo?> result = await repo.checkForUpdate();
    if (!mounted) return;
    result.fold((Failure _) {}, (AppUpdateInfo? info) {
      if (info != null && mounted) {
        showAppUpdateDialog(context, info: info, repository: repo);
      }
    });
  }

  static final List<({String? slug, IconData icon})> _categories =
      <({String? slug, IconData icon})>[
    (slug: null, icon: Icons.grid_view_rounded),
    ...kestaCategories.map(
      (KestaCategoryMeta c) => (
        slug: c.slug,
        icon: c.icon,
      ),
    ),
  ];

  Future<void> _confirmDelete(
    BuildContext context,
    ReceiptEntity receipt,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.homeDeleteTicketTitle, style: AppTextStyles.baseSemiBold),
        content: Text(
          l10n.homeDeleteTicketConfirm(receipt.merchantName),
          style: AppTextStyles.sm,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              l10n.actionDelete,
              style: AppTextStyles.smMedium.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<TicketsCubit>().deleteReceipt(receipt.id);
    }
  }

  void _showTicketOptions(BuildContext context, ReceiptEntity receipt) {
    final AppLocalizations l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space20,
            vertical: AppTokens.space16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(receipt.merchantName, style: AppTextStyles.baseSemiBold),
              Text(
                '${receipt.formattedDateForLocale(l10n.localeName)} • ${formatCents(receipt.totalCents, currency: receipt.currency)}',
                style: AppTextStyles.xs,
              ),
              const SizedBox(height: AppTokens.space16),
              ListTile(
                leading: Icon(Icons.receipt_long_rounded, color: AppColors.text),
                title: Text(l10n.homeViewDetails, style: AppTextStyles.base),
                onTap: () {
                  Navigator.of(ctx).pop();
                  context.push('/tickets/${receipt.id}');
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                title: Text(l10n.homeDeleteTicketAction,
                    style: AppTextStyles.base.copyWith(color: AppColors.danger)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _confirmDelete(context, receipt);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (BuildContext context, TicketsState state) {
        final List<ReceiptEntity> filteredList = _selectedCategorySlug == null
            ? state.receipts
            : state.receipts
                .where((ReceiptEntity r) => r.categorySlug == _selectedCategorySlug)
                .toList();

        final int totalSpentAll = state.receipts.fold<int>(
          0,
          (int acc, ReceiptEntity r) => acc + r.totalCents,
        );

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
                            AppTokens.space12,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Semantics(
                                  button: true,
                                  label: l10n.homeSettingsTooltip,
                                  child: InkWell(
                                    borderRadius: AppTokens.borderPill,
                                    onTap: () => context.push('/settings'),
                                    child: CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppColors.accent,
                                      child: Text(
                                        state.user.avatarInitial,
                                        style: AppTextStyles.baseSemiBold
                                            .copyWith(
                                              color: AppColors.onAccent,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: <Widget>[
                                    if (state.isOfflineSimulated)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppTokens.space12,
                                          vertical: AppTokens.space4,
                                        ),
                                        margin: const EdgeInsets.only(
                                          right: AppTokens.space8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.warning.withValues(alpha: 0.15),
                                          borderRadius: AppTokens.borderPill,
                                          border: Border.all(
                                            color: AppColors.warning.withValues(alpha: 0.6),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            Icon(
                                              Icons.wifi_off_rounded,
                                              size: 14,
                                              color: AppColors.warning,
                                            ),
                                            const SizedBox(width: AppTokens.space4),
                                            Text(
                                              l10n.offlineChip,
                                              style: AppTextStyles.xs.copyWith(
                                                color: AppColors.warning,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    IconButton(
                                      tooltip: l10n.recurringTooltip,
                                      onPressed: () =>
                                          context.push('/recurring'),
                                      icon: Icon(
                                        Icons.repeat_rounded,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: l10n.homeSearchTooltip,
                                      onPressed: () =>
                                          context.push('/tickets/search'),
                                      icon: Icon(
                                        Icons.search_rounded,
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space20,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  l10n.homeWelcomeBack,
                                  style: AppTextStyles.xs,
                                ),
                                const SizedBox(height: AppTokens.space4),
                                Text(
                                  state.user.displayName,
                                  style: AppTextStyles.lg,
                                ),
                                const SizedBox(height: AppTokens.space16),

                                // Quick Overview Banner if receipts exist
                                if (state.receipts.isNotEmpty) ...<Widget>[
                                  StaggeredReveal(
                                    index: 0,
                                    child: TactilePress(
                                      pressedScale: 0.98,
                                      child: InkWell(
                                        borderRadius: AppTokens.borderLg,
                                        onTap: () => context.go('/analytics'),
                                        child: Container(
                                          padding: const EdgeInsets.all(
                                            AppTokens.space16,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surface,
                                            borderRadius: AppTokens.borderLg,
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: <Widget>[
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: <Widget>[
                                                    Text(
                                                      l10n.homeTotalSpentLabel,
                                                      style: AppTextStyles.xs,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(
                                                      height: AppTokens.space4,
                                                    ),
                                                    AnimatedMetricText(
                                                      formatCents(
                                                        totalSpentAll,
                                                        currency: state
                                                            .user
                                                            .defaultCurrency,
                                                      ),
                                                      style:
                                                          AppTextStyles.amountAccent,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: AppTokens.space12,
                                                  vertical: AppTokens.space4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.surfaceElevated,
                                                  borderRadius:
                                                      AppTokens.borderPill,
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: <Widget>[
                                                    Text(
                                                      l10n.homeReceiptCount(
                                                        state.receipts.length,
                                                      ),
                                                      style: AppTextStyles.xs
                                                          .copyWith(
                                                        color: AppColors.accentText,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Icon(
                                                      Icons.chevron_right_rounded,
                                                      size: 16,
                                                      color: AppColors.accentText,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppTokens.space16),
                                ],

                                // Category Filter horizontal pills
                                if (state.receipts.isNotEmpty) ...<Widget>[
                                  SizedBox(
                                    height: 36,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: _categories.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: AppTokens.space8),
                                      itemBuilder: (BuildContext _, int idx) {
                                        final ({IconData icon, String? slug}) cat =
                                            _categories[idx];
                                        final String catLabel = cat.slug == null
                                            ? l10n.catAll
                                            : localizedCategoryLabel(
                                                cat.slug,
                                                l10n,
                                              );
                                        final bool isSelected =
                                            _selectedCategorySlug == cat.slug;
                                        return TactilePress(
                                          pressedScale: 0.94,
                                          child: InkWell(
                                            borderRadius: AppTokens.borderPill,
                                            onTap: () {
                                              setState(() {
                                                _selectedCategorySlug = cat.slug;
                                              });
                                            },
                                            child: AnimatedContainer(
                                              duration: AppTokens.motionBase,
                                              curve: AppTokens.motionCurve,
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: AppTokens.space12,
                                                vertical: AppTokens.space4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isSelected
                                                    ? AppColors.accent
                                                    : AppColors.surface,
                                                borderRadius:
                                                    AppTokens.borderPill,
                                                border: Border.all(
                                                  color: isSelected
                                                      ? AppColors.accent
                                                      : AppColors.border,
                                                ),
                                                boxShadow: isSelected
                                                    ? <BoxShadow>[
                                                        BoxShadow(
                                                          color: AppColors.accent
                                                              .withValues(alpha: 0.3),
                                                          blurRadius: 10,
                                                          offset: const Offset(0, 2),
                                                        ),
                                                      ]
                                                    : const <BoxShadow>[],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: <Widget>[
                                                  Icon(
                                                    cat.icon,
                                                    size: 16,
                                                    color: isSelected
                                                        ? AppColors.onAccent
                                                        : AppColors.textMuted,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    catLabel,
                                                    style: AppTextStyles.xs
                                                        .copyWith(
                                                      color: isSelected
                                                          ? AppColors.onAccent
                                                          : AppColors.text,
                                                      fontWeight: isSelected
                                                          ? FontWeight.w600
                                                          : FontWeight.w400,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: AppTokens.space16),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (state.status == TicketsStatus.loading &&
                            state.receipts.isEmpty)
                          const SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              AppTokens.space20,
                              0,
                              AppTokens.space20,
                              120,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: KestaShimmerScope(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    HomeHeaderSkeleton(),
                                    ReceiptSkeletonList(itemCount: 5),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else if (filteredList.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _selectedCategorySlug != null
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        AppTokens.space32,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            Icons.filter_list_off_rounded,
                                            size: 48,
                                            color: AppColors.textMuted,
                                          ),
                                          const SizedBox(
                                            height: AppTokens.space12,
                                          ),
                                          Text(
                                            l10n.homeCategoryEmptyTitle,
                                            style: AppTextStyles.baseSemiBold,
                                          ),
                                          const SizedBox(
                                            height: AppTokens.space8,
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              setState(() {
                                                _selectedCategorySlug = null;
                                              });
                                            },
                                            child: Text(
                                              l10n.homeViewAllReceipts,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : const _EmptyReceiptsView(),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppTokens.space20,
                              0,
                              AppTokens.space20,
                              120,
                            ),
                            sliver: SliverList.separated(
                              itemCount: filteredList.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppTokens.space12),
                              itemBuilder: (BuildContext context, int index) {
                                final ReceiptEntity r = filteredList[index];
                                return StaggeredReveal(
                                  key: ValueKey<String>(
                                    '${_selectedCategorySlug ?? 'all'}_${r.id}',
                                  ),
                                  index: index + 1,
                                  child: ReceiptSummaryCard(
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
                                    isRecurring: r.isRecurring,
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
                                    onLongPress: () =>
                                        _showTicketOptions(context, r),
                                  ),
                                );
                              },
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
                    selectedIndex: 0,
                    onTabSelected: (int idx) {
                      if (idx == 1) {
                        context.go('/analytics');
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

class _EmptyReceiptsView extends StatelessWidget {
  const _EmptyReceiptsView();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppTokens.space16),
            Text(l10n.homeEmptyTitle, style: AppTextStyles.baseSemiBold),
            const SizedBox(height: AppTokens.space8),
            Text(
              l10n.homeEmptySubtitle,
              style: AppTextStyles.xs,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}