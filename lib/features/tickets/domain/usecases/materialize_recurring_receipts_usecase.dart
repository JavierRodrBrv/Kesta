import 'dart:math' as math;

import '../entities/ticket_entities.dart';

/// Pure domain use case that generates missing monthly occurrences for all
/// active recurring receipt series up to the calendar month of [now].
final class MaterializeRecurringReceiptsUseCase {
  const MaterializeRecurringReceiptsUseCase();

  List<ReceiptEntity> call({
    required List<ReceiptEntity> receipts,
    DateTime? now,
  }) {
    final DateTime refNow = now ?? DateTime.now();
    final Map<String, List<ReceiptEntity>> grouped = _groupBySeries(receipts);
    return <ReceiptEntity>[
      for (final MapEntry<String, List<ReceiptEntity>> entry in grouped.entries)
        ..._materializeSeries(entry.key, entry.value, refNow),
    ];
  }

  Map<String, List<ReceiptEntity>> _groupBySeries(List<ReceiptEntity> receipts) {
    final Map<String, List<ReceiptEntity>> grouped =
        <String, List<ReceiptEntity>>{};
    for (final ReceiptEntity r in receipts) {
      final String? sid = _resolveSeriesId(r);
      if (sid != null) {
        grouped.putIfAbsent(sid, () => <ReceiptEntity>[]).add(r);
      }
    }
    return grouped;
  }

  String? _resolveSeriesId(ReceiptEntity receipt) {
    final String trimmed = (receipt.recurringSeriesId ?? '').trim();
    if (trimmed.isNotEmpty) return trimmed;
    return receipt.isRecurring ? receipt.id : null;
  }

  List<ReceiptEntity> _materializeSeries(
    String seriesId,
    List<ReceiptEntity> series,
    DateTime refNow,
  ) {
    final ReceiptEntity latest = _latestReceipt(series);
    if (!latest.isRecurring || !latest.isRecurringActive) {
      return const <ReceiptEntity>[];
    }
    final Set<(int, int)> existing = _existingMonths(series);
    return _generateMissingMonths(seriesId, latest, existing, refNow);
  }

  ReceiptEntity _latestReceipt(List<ReceiptEntity> series) => series.reduce(
    (ReceiptEntity a, ReceiptEntity b) =>
        b.purchaseDate.isAfter(a.purchaseDate) ? b : a,
  );

  Set<(int, int)> _existingMonths(List<ReceiptEntity> series) => <(int, int)>{
    for (final ReceiptEntity r in series)
      (r.purchaseDate.year, r.purchaseDate.month),
  };

  List<ReceiptEntity> _generateMissingMonths(
    String seriesId,
    ReceiptEntity latest,
    Set<(int, int)> existing,
    DateTime refNow,
  ) {
    final int start = _monthIndex(latest.purchaseDate) + 1;
    final int end = _monthIndex(refNow);
    return <ReceiptEntity>[
      for (int m = start; m <= end; m++)
        if (!existing.contains((m ~/ 12, (m % 12) + 1)))
          _buildInstance(seriesId, latest, m ~/ 12, (m % 12) + 1),
    ];
  }

  int _monthIndex(DateTime date) => date.year * 12 + (date.month - 1);

  String _deterministicId(String seriesId, int year, int month) =>
      'rcp-rec-$seriesId-$year-${month.toString().padLeft(2, '0')}';

  DateTime _clampedDate(int year, int month, int desiredDay) {
    final int lastDay = DateTime(year, month + 1, 0).day;
    final int safeDay = math.min(math.max(desiredDay, 1), lastDay);
    return DateTime(year, month, safeDay);
  }

  int _resolvedDay(ReceiptEntity tpl) =>
      (tpl.recurringDay ?? tpl.purchaseDate.day).clamp(1, 31);

  ReceiptEntity _buildInstance(
    String seriesId,
    ReceiptEntity tpl,
    int year,
    int month,
  ) {
    final String id = _deterministicId(seriesId, year, month);
    final int day = _resolvedDay(tpl);
    return tpl.copyWith(
      id: id,
      purchaseDate: _clampedDate(year, month, day),
      items: _cloneItems(tpl.items, id),
      recurringSeriesId: seriesId,
      recurringDay: day,
      clearImages: true,
    );
  }

  List<ReceiptLineItem> _cloneItems(
    List<ReceiptLineItem> items,
    String receiptId,
  ) => <ReceiptLineItem>[
    for (int i = 0; i < items.length; i++)
      items[i].copyWith(id: '$receiptId-itm-${i + 1}'),
  ];
}
