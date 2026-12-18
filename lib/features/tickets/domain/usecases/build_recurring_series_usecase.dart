import '../entities/ticket_entities.dart';

/// Pure domain use case that groups recurring receipts by series and builds
/// immutable summaries ordered by active status first, then descending amount.
final class BuildRecurringSeriesUseCase {
  const BuildRecurringSeriesUseCase();

  List<RecurringExpenseEntity> call(List<ReceiptEntity> receipts) {
    final Map<String, List<ReceiptEntity>> grouped = _groupRecurring(receipts);
    final List<RecurringExpenseEntity> series = <RecurringExpenseEntity>[
      for (final MapEntry<String, List<ReceiptEntity>> e in grouped.entries)
        _toRecurringEntity(e.key, e.value),
    ]..sort(_compareSeries);
    return series;
  }

  Map<String, List<ReceiptEntity>> _groupRecurring(
    List<ReceiptEntity> receipts,
  ) {
    final Map<String, List<ReceiptEntity>> grouped =
        <String, List<ReceiptEntity>>{};
    for (final ReceiptEntity r in receipts) {
      if (!r.isRecurring) continue;
      grouped.putIfAbsent(_seriesKey(r), () => <ReceiptEntity>[]).add(r);
    }
    return grouped;
  }

  String _seriesKey(ReceiptEntity receipt) {
    final String trimmed = (receipt.recurringSeriesId ?? '').trim();
    return trimmed.isNotEmpty ? trimmed : receipt.id;
  }

  ReceiptEntity _latestReceipt(List<ReceiptEntity> items) => items.reduce(
    (ReceiptEntity a, ReceiptEntity b) =>
        b.purchaseDate.isAfter(a.purchaseDate) ? b : a,
  );

  RecurringExpenseEntity _toRecurringEntity(
    String seriesId,
    List<ReceiptEntity> items,
  ) => RecurringExpenseEntity.fromSeries(
    seriesId: seriesId,
    latest: _latestReceipt(items),
    occurrenceCount: items.length,
  );

  int _compareSeries(RecurringExpenseEntity a, RecurringExpenseEntity b) {
    if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
    final int byAmount = b.amountCents.compareTo(a.amountCents);
    if (byAmount != 0) return byAmount;
    return a.merchantName.toLowerCase().compareTo(b.merchantName.toLowerCase());
  }
}
