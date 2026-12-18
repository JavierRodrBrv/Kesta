import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

/// S05 — Detalles del Ticket (Encabezado, Foto Física Ampliable con Zoom, Productos e IVA)
class TicketDetailsScreen extends StatelessWidget {
  const TicketDetailsScreen({required this.receiptId, super.key});

  final String receiptId;

  static const String _supabaseStoragePublicBase =
      'https://jhvdnlqqpxtlopzuelsb.supabase.co/storage/v1/object/public/receipt-images/';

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
      if (context.mounted) {
        context.go('/');
      }
    }
  }

  void _showZoomableReceipt(BuildContext context, ReceiptEntity receipt) {
    final AppLocalizations l10n = context.l10n;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (BuildContext ctx) {
        return _ZoomableReceiptDialog(
          imageChild: _buildReceiptImage(receipt, l10n, fit: BoxFit.contain),
        );
      },
    );
  }

  Widget _buildReceiptImage(
    ReceiptEntity receipt,
    AppLocalizations l10n, {
    BoxFit fit = BoxFit.cover,
  }) {
    final bool isPdf = (receipt.imageLocalPath?.toLowerCase().endsWith('.pdf') ?? false) ||
        (receipt.imageStoragePath?.toLowerCase().endsWith('.pdf') ?? false);
    if (isPdf) {
      final String fileName = receipt.imageLocalPath != null
          ? receipt.imageLocalPath!.split(RegExp(r'[/\\]')).last
          : 'Ticket_documento.pdf';
      return Container(
        color: AppColors.surfaceElevated,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.picture_as_pdf_rounded, color: AppColors.accentText, size: 52),
            const SizedBox(height: AppTokens.space8),
            Text(
              fileName,
              style: AppTextStyles.smMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              l10n.addModalImportFileDesc,
              style: AppTextStyles.xs,
            ),
          ],
        ),
      );
    }
    if (!kIsWeb && receipt.imageLocalPath != null) {
      final File localFile = File(receipt.imageLocalPath!);
      if (localFile.existsSync()) {
        return Image.file(
          localFile,
          fit: fit,
          errorBuilder: (_, _, _) => _fallbackImagePlaceholder(l10n),
        );
      }
    }
    if (receipt.imageStoragePath != null && receipt.imageStoragePath!.isNotEmpty) {
      final String fullUrl = '$_supabaseStoragePublicBase${receipt.imageStoragePath}';
      return Image.network(
        fullUrl,
        fit: fit,
        loadingBuilder: (_, Widget child, ImageChunkEvent? progress) {
          if (progress == null) return child;
          return Center(
            child: CircularProgressIndicator(color: AppColors.accentText),
          );
        },
        errorBuilder: (_, _, _) => _fallbackImagePlaceholder(l10n),
      );
    }
    return _fallbackImagePlaceholder(l10n);
  }

  Widget _fallbackImagePlaceholder(AppLocalizations l10n) {
    return Container(
      color: AppColors.surfaceElevated,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.receipt_long_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: AppTokens.space8),
          Text(l10n.detailsPhotoTitle, style: AppTextStyles.xs),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (BuildContext context, TicketsState state) {
        final ReceiptEntity? receipt = state.receipts
            .where((ReceiptEntity r) => r.id == receiptId)
            .firstOrNull ??
            (state.selectedReceipt?.id == receiptId
                ? state.selectedReceipt
                : null);

        if (receipt == null) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(title: Text(l10n.detailsTitle)),
            body: Center(
              child: Text(l10n.detailsNotFound, style: AppTextStyles.sm),
            ),
          );
        }

        final bool hasPhoto =
            receipt.imageLocalPath != null || receipt.imageStoragePath != null;

        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            leading: IconButton(
              tooltip: l10n.actionBack,
              icon: Icon(
                Icons.arrow_back_rounded,
                color: AppColors.accentText,
              ),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
            title: Text(l10n.detailsTitle),
            actions: <Widget>[
              IconButton(
                tooltip: l10n.detailsEditTooltip,
                icon: Icon(
                  Icons.edit_outlined,
                  color: AppColors.accentText,
                ),
                onPressed: () {
                  context.read<TicketsCubit>().startEditingExisting(receipt);
                  context.push('/tickets/review');
                },
              ),
              IconButton(
                tooltip: l10n.detailsDeleteTooltip,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
                onPressed: () => _confirmDelete(context, receipt),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: CustomScrollView(
                slivers: <Widget>[
                  // 1. Resumen Principal del Ticket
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        receipt.merchantName,
                                        style: AppTextStyles.xl,
                                      ),
                                      const SizedBox(height: AppTokens.space4),
                                      Text(
                                        receipt.formattedDateForLocale(
                                        l10n.localeName,
                                      ),
                                        style: AppTextStyles.xs,
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    Text(
                                      formatCents(
                                        receipt.totalCents,
                                        currency: receipt.currency,
                                      ),
                                      style: AppTextStyles.xl.copyWith(
                                        color: AppColors.accentText,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: AppTokens.space4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTokens.space8,
                                        vertical: AppTokens.space4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceElevated,
                                        borderRadius: AppTokens.borderPill,
                                      ),
                                      child: Text(
                                        localizedCategoryLabel(
                                          receipt.categorySlug,
                                          l10n,
                                        ),
                                        style: AppTextStyles.xs.copyWith(
                                          color: AppColors.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (receipt.isDeductible ||
                                receipt.isRecurring) ...<Widget>[
                              const SizedBox(height: AppTokens.space12),
                              Wrap(
                                spacing: AppTokens.space8,
                                runSpacing: AppTokens.space8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  if (receipt.isDeductible)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTokens.space8,
                                        vertical: AppTokens.space4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.accent.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: AppTokens.borderSm,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            Icons.receipt_rounded,
                                            size: 14,
                                            color: AppColors.accentText,
                                          ),
                                          const SizedBox(
                                            width: AppTokens.space4,
                                          ),
                                          Text(
                                            l10n.detailsDeductibleBadge,
                                            style: AppTextStyles.xs.copyWith(
                                              color: AppColors.accentText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (receipt.isRecurring) ...<Widget>[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTokens.space8,
                                        vertical: AppTokens.space4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.accent.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: AppTokens.borderSm,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            Icons.repeat_rounded,
                                            size: 14,
                                            color: AppColors.accentText,
                                          ),
                                          const SizedBox(
                                            width: AppTokens.space4,
                                          ),
                                          Text(
                                            l10n.recurringDetailsBadge(
                                              receipt.recurringDay ??
                                                  receipt.purchaseDate.day,
                                            ),
                                            style: AppTextStyles.xs.copyWith(
                                              color: AppColors.accentText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.accentText,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppTokens.space8,
                                          vertical: AppTokens.space4,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () =>
                                          context.push('/recurring'),
                                      icon: const Icon(
                                        Icons.open_in_new_rounded,
                                        size: 14,
                                      ),
                                      label: Text(
                                        l10n.recurringManageAction,
                                        style: AppTextStyles.xs.copyWith(
                                          color: AppColors.accentText,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 2. Foto del Ticket Físico con Visor Zoomable
                  if (hasPhoto)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space20,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: GestureDetector(
                          onTap: () => _showZoomableReceipt(context, receipt),
                          child: Container(
                            height: 180,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppTokens.borderLg,
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.3),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                _buildReceiptImage(receipt, l10n),
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: <Color>[
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.75),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: AppTokens.space12,
                                  left: AppTokens.space16,
                                  right: AppTokens.space16,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          const Icon(
                                            Icons.image_search_rounded,
                                            color: AppColors.onAccent,
                                            size: 20,
                                          ),
                                          const SizedBox(width: AppTokens.space8),
                                          Text(
                                            l10n.detailsPhotoTitle,
                                            style: AppTextStyles.smMedium
                                                .copyWith(
                                                  color: AppColors.onAccent,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppTokens.space12,
                                          vertical: AppTokens.space4,
                                        ),
                                        decoration: const BoxDecoration(
                                          color: AppColors.accent,
                                          borderRadius: AppTokens.borderPill,
                                        ),
                                        child: Text(
                                          l10n.detailsPhotoTapHint,
                                          style: AppTextStyles.xs.copyWith(
                                            color: AppColors.onAccent,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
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

                  // 3. Título de Productos
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.space20,
                      AppTokens.space20,
                      AppTokens.space20,
                      AppTokens.space8,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.detailsProductsHeader,
                            style: AppTextStyles.lg,
                          ),
                          const SizedBox(height: AppTokens.space4),
                          Text(
                            l10n.detailsProductsHint,
                            style: AppTextStyles.xs,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 4. Lista de Líneas de Productos
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space20,
                    ),
                    sliver: SliverList.separated(
                      itemCount: receipt.items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTokens.space12),
                      itemBuilder: (BuildContext context, int index) {
                        final ReceiptLineItem item = receipt.items[index];
                        return ProductLineCard(
                          productName: item.rawName,
                          quantityLabel: l10n.detailsQuantityLabel(
                            item.quantity.toStringAsFixed(0),
                          ),
                          formattedPrice: formatCents(
                            item.totalPriceCents,
                            currency: receipt.currency,
                          ),
                          onTap: () async {
                            final String normalized =
                                item.normalizedName.trim().isNotEmpty
                                    ? item.normalizedName.trim()
                                    : normalizeProductName(item.rawName);
                            if (normalized.isEmpty) return;
                            final TicketsCubit cubit =
                                context.read<TicketsCubit>();
                            await cubit.loadProductPriceHistory(normalized);
                            if (context.mounted) {
                              context.push(
                                Uri(
                                  path: '/products/history',
                                  queryParameters: <String, String>{
                                    'name': normalized,
                                  },
                                ).toString(),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),

                  // 5. Desglose de Impuestos (IVA) si está disponible
                  if (receipt.taxBreakdown.isNotEmpty) ...<Widget>[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTokens.space20,
                        AppTokens.space24,
                        AppTokens.space20,
                        AppTokens.space8,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          l10n.detailsVatHeader,
                          style: AppTextStyles.baseSemiBold,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space20,
                      ),
                      sliver: SliverList.separated(
                        itemCount: receipt.taxBreakdown.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppTokens.space8),
                        itemBuilder: (BuildContext context, int index) {
                          final TaxBreakdownLine tax =
                              receipt.taxBreakdown[index];
                          return Container(
                            padding: const EdgeInsets.all(AppTokens.space12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppTokens.borderMd,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  l10n.detailsVatRate(tax.ratePercent),
                                  style: AppTextStyles.smMedium,
                                ),
                                Text(
                                  l10n.detailsVatLine(
                                    formatCents(
                                      tax.vatCents,
                                      currency: receipt.currency,
                                    ),
                                    formatCents(
                                      tax.netCents,
                                      currency: receipt.currency,
                                    ),
                                  ),
                                  style: AppTextStyles.xs,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppTokens.space32),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ZoomableReceiptDialog extends StatefulWidget {
  const _ZoomableReceiptDialog({required this.imageChild});

  final Widget imageChild;

  @override
  State<_ZoomableReceiptDialog> createState() => _ZoomableReceiptDialogState();
}

class _ZoomableReceiptDialogState extends State<_ZoomableReceiptDialog> {
  final TransformationController _transformController =
      TransformationController();

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _transformController,
              minScale: 1.0,
              maxScale: 6.0,
              boundaryMargin: const EdgeInsets.all(AppTokens.space24),
              child: Center(child: widget.imageChild),
            ),
          ),
          Positioned(
            top: 40,
            right: 20,
            child: IconButton(
              tooltip: l10n.actionClose,
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
              icon: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 28,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space16,
                  vertical: AppTokens.space8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: AppTokens.borderPill,
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.pinch_rounded,
                      color: Colors.white70,
                      size: 18,
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Text(
                      l10n.detailsPhotoTapHint,
                      style: AppTextStyles.xs.copyWith(color: Colors.white),
                    ),
                    const SizedBox(width: AppTokens.space12),
                    TextButton(
                      onPressed: () =>
                          _transformController.value = Matrix4.identity(),
                      child: Text(
                        '1x',
                        style: AppTextStyles.xs.copyWith(
                          color: AppColors.onAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}