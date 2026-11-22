import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../domain/entities/ticket_entities.dart';
import '../bloc/tickets_cubit.dart';

/// S04 — Revisar / Editar Ticket (Line-by-Line AI Verification Editor con vista previa de foto)
class ReviewTicketScreen extends StatefulWidget {
  const ReviewTicketScreen({super.key});

  @override
  State<ReviewTicketScreen> createState() => _ReviewTicketScreenState();
}

class _ReviewTicketScreenState extends State<ReviewTicketScreen> {
  late TextEditingController _dateController;
  late TextEditingController _merchantController;

  @override
  void initState() {
    super.initState();
    final ReceiptEntity? draft = context.read<TicketsCubit>().state.activeDraft;
    final DateTime now = DateTime.now();
    _dateController = TextEditingController(
      text: draft?.slashDate ?? '${now.day}/${now.month}/${now.year}',
    );
    _merchantController = TextEditingController(
      text: draft?.merchantName ?? 'Comercio',
    );
  }

  @override
  void dispose() {
    _dateController.dispose();
    _merchantController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppColors.accent,
              surface: AppColors.surface,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dateController.text =
            '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
      if (!mounted) return;
      context.read<TicketsCubit>().updateDraftDate(picked);
    }
  }

  Future<void> _confirmAndSave() async {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    cubit.updateDraftMerchant(_merchantController.text);

    final String dateStr = _dateController.text.trim();
    if (dateStr.isNotEmpty) {
      try {
        DateTime? parsed;
        if (dateStr.contains('/')) {
          final List<String> parts = dateStr.split('/');
          if (parts.length == 3) {
            final int day = int.parse(parts[0]);
            final int month = int.parse(parts[1]);
            final int year = int.parse(parts[2]);
            parsed = DateTime(year, month, day);
          }
        } else if (dateStr.contains('-')) {
          parsed = DateTime.tryParse(dateStr);
        }
        if (parsed != null) {
          cubit.updateDraftDate(parsed);
        }
      } catch (_) {}
    }

    final bool ok = await cubit.saveDraftReceipt();
    if (!mounted) return;
    if (ok) {
      final String? savedId = cubit.state.selectedReceipt?.id;
      if (savedId != null) {
        context.pushReplacement('/tickets/$savedId');
      } else {
        context.go('/');
      }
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
        title: const Text('Editar Ticket'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Confirmar y guardar en Kesta',
            icon: Icon(Icons.check_rounded, color: AppColors.accentText),
            onPressed: _confirmAndSave,
          ),
        ],
      ),
      body: BlocBuilder<TicketsCubit, TicketsState>(
        builder: (BuildContext context, TicketsState state) {
          final ReceiptEntity? draft = state.activeDraft;
          if (draft == null) {
            return Center(
              child: Text('No hay ningún borrador activo.', style: AppTextStyles.sm),
            );
          }

          final bool hasLocalPhoto = draft.imageLocalPath != null &&
              File(draft.imageLocalPath!).existsSync();

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(AppTokens.space16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppTokens.borderLg,
                        ),
                        child: Column(
                          children: <Widget>[
                            if (hasLocalPhoto) ...<Widget>[
                              ClipRRect(
                                borderRadius: AppTokens.borderMd,
                                child: Image.file(
                                  File(draft.imageLocalPath!),
                                  height: 140,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: AppTokens.space12),
                            ],
                            DarkTextField(
                              label: 'Comercio',
                              controller: _merchantController,
                              nestedInSurface: true,
                            ),
                            const SizedBox(height: AppTokens.space12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                Expanded(
                                  child: DarkTextField(
                                    label: 'Fecha (DD/MM/AAAA)',
                                    controller: _dateController,
                                    nestedInSurface: true,
                                  ),
                                ),
                                const SizedBox(width: AppTokens.space8),
                                IconButton.filledTonal(
                                  tooltip: 'Seleccionar fecha',
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.surfaceElevated,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: AppTokens.borderMd,
                                    ),
                                    padding: const EdgeInsets.all(AppTokens.space12),
                                  ),
                                  onPressed: _pickDate,
                                  icon: Icon(
                                    Icons.calendar_month_rounded,
                                    color: AppColors.accentText,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space20,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text('Productos', style: AppTextStyles.baseSemiBold),
                          PrimaryGradientButton(
                            label: 'Añadir',
                            icon: Icons.add_circle_outline_rounded,
                            isCompact: true,
                            onPressed: () =>
                                context.read<TicketsCubit>().addDraftLineItem(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.space16,
                      AppTokens.space12,
                      AppTokens.space16,
                      AppTokens.space48,
                    ),
                    sliver: SliverList.separated(
                      itemCount: draft.items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTokens.space16),
                      itemBuilder: (BuildContext context, int index) {
                        final ReceiptLineItem item = draft.items[index];
                        return _EditableLineItemCardWidget(
                          key: ValueKey<String>(item.id),
                          index: index,
                          item: item,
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

class _EditableLineItemCardWidget extends StatefulWidget {
  const _EditableLineItemCardWidget({
    required this.index,
    required this.item,
    super.key,
  });

  final int index;
  final ReceiptLineItem item;

  @override
  State<_EditableLineItemCardWidget> createState() =>
      _EditableLineItemCardWidgetState();
}

class _EditableLineItemCardWidgetState
    extends State<_EditableLineItemCardWidget> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _priceKgCtrl;
  late final TextEditingController _totalCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.item.rawName);
    _qtyCtrl = TextEditingController(
      text: widget.item.quantity.toStringAsFixed(0),
    );
    _unitCtrl = TextEditingController(
      text: (widget.item.unitPriceCents / 100).toStringAsFixed(2),
    );
    _weightCtrl = TextEditingController(
      text: widget.item.weightKg.toStringAsFixed(2),
    );
    _priceKgCtrl = TextEditingController(
      text: (widget.item.pricePerKgCents / 100).toStringAsFixed(2),
    );
    _totalCtrl = TextEditingController(
      text: (widget.item.totalPriceCents / 100).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    _weightCtrl.dispose();
    _priceKgCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  void _syncItem() {
    final double qty = double.tryParse(_qtyCtrl.text) ?? 1.0;
    final int unitCents =
        ((double.tryParse(_unitCtrl.text) ?? 0.0) * 100).round();
    final double weight = double.tryParse(_weightCtrl.text) ?? 0.0;
    final int kgCents =
        ((double.tryParse(_priceKgCtrl.text) ?? 0.0) * 100).round();
    final int computedTotal = weight > 0 && kgCents > 0
        ? (weight * kgCents).round()
        : (qty * unitCents).round();
    _totalCtrl.text = (computedTotal / 100).toStringAsFixed(2);

    context.read<TicketsCubit>().updateDraftLineItem(
      widget.index,
      widget.item.copyWith(
        rawName: _nameCtrl.text,
        normalizedName: _nameCtrl.text,
        quantity: qty,
        unitPriceCents: unitCents,
        weightKg: weight,
        pricePerKgCents: kgCents,
        totalPriceCents: computedTotal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppTokens.borderMd,
        border: Border.all(color: AppColors.borderInput),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('#${widget.item.lineIndex}', style: AppTextStyles.smMedium),
              IconButton(
                tooltip: 'Eliminar producto #${widget.item.lineIndex}',
                onPressed: () => context
                    .read<TicketsCubit>()
                    .removeDraftLineItem(widget.index),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          DarkTextField(
            label: 'Nombre',
            controller: _nameCtrl,
            nestedInSurface: true,
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: <Widget>[
              Expanded(
                child: DarkTextField(
                  label: 'Cantidad',
                  controller: _qtyCtrl,
                  keyboardType: TextInputType.number,
                  nestedInSurface: true,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: DarkTextField(
                  label: 'Precio unitario',
                  controller: _unitCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: <Widget>[
              Expanded(
                child: DarkTextField(
                  label: 'Peso (kg)',
                  controller: _weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: DarkTextField(
                  label: 'Precio por kg',
                  controller: _priceKgCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: <Widget>[
              Expanded(
                child: DarkTextField(
                  label: 'Precio total',
                  controller: _totalCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  nestedInSurface: true,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              TextButton.icon(
                onPressed: _syncItem,
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: const Text('Recalcular'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}