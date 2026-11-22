import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_motion.dart';
import '../../../../core/widgets/kesta_primitives.dart';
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
  String? _selectedCategorySlug;

  static const List<({String? slug, String label, IconData icon})> _categories =
      <({String? slug, String label, IconData icon})>[
    (slug: null, label: 'Todos', icon: Icons.grid_view_rounded),
    (slug: 'supermarket', label: 'Supermercado', icon: Icons.shopping_cart_outlined),
    (slug: 'health', label: 'Salud y Farmacia', icon: Icons.medical_services_outlined),
    (slug: 'restaurant', label: 'Restaurantes', icon: Icons.restaurant_rounded),
    (slug: 'shopping', label: 'Compras', icon: Icons.shopping_bag_outlined),
    (slug: 'transport', label: 'Transporte', icon: Icons.directions_car_outlined),
  ];

  Future<void> _confirmDelete(
    BuildContext context,
    ReceiptEntity receipt,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Eliminar ticket', style: AppTextStyles.baseSemiBold),
        content: Text(
          '¿Seguro que deseas borrar el ticket de ${receipt.merchantName}?',
          style: AppTextStyles.sm,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Eliminar',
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
                '${receipt.formattedDate} • ${formatCents(receipt.totalCents, currency: receipt.currency)}',
                style: AppTextStyles.xs,
              ),
              const SizedBox(height: AppTokens.space16),
              ListTile(
                leading: Icon(Icons.receipt_long_rounded, color: AppColors.text),
                title: Text('Ver detalles del ticket', style: AppTextStyles.base),
                onTap: () {
                  Navigator.of(ctx).pop();
                  context.push('/tickets/${receipt.id}');
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                title: Text('Eliminar ticket',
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
                    child: CustomScrollView(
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
                                  label: 'Abrir ajustes y perfil',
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
                                              AppStrings.isEnglish(state.user.preferredLocale)
                                                  ? 'Offline Mode'
                                                  : 'Modo Offline',
                                              style: AppTextStyles.xs.copyWith(
                                                color: AppColors.warning,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    IconButton(
                                      tooltip: 'Buscar tickets',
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
                                  'Bienvenido de nuevo,',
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
                                                      'Gasto registrado en tickets',
                                                      style: AppTextStyles.xs,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(
                                                      height: AppTokens.space4,
                                                    ),
                                                    AnimatedMetricText(
                                                      formatCents(totalSpentAll),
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
                                                      '${state.receipts.length} ${state.receipts.length == 1 ? "ticket" : "tickets"}',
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
                                        final ({IconData icon, String label, String? slug}) cat =
                                            _categories[idx];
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
                                                    cat.label,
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
                        if (filteredList.isEmpty)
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
                                            'No hay tickets en esta categoría',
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
                                            child: const Text('Ver todos los tickets'),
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
                                    formattedDate: r.formattedDate,
                                    categorySlug: r.categorySlug,
                                    categoryName: r.categoryName,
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
            Text('Tu cesta está vacía', style: AppTextStyles.baseSemiBold),
            const SizedBox(height: AppTokens.space8),
            Text(
              'Escanea tu primer ticket con el botón central para extraer tus compras con IA.',
              style: AppTextStyles.xs,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}