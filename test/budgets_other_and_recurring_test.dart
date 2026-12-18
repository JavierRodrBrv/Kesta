import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:kesta_app/core/error/failures.dart';
import 'package:kesta_app/core/network/connectivity_service.dart';
import 'package:kesta_app/core/widgets/kesta_primitives.dart';
import 'package:kesta_app/features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'package:kesta_app/features/tickets/domain/entities/ticket_entities.dart';
import 'package:kesta_app/features/tickets/domain/usecases/build_recurring_series_usecase.dart';
import 'package:kesta_app/features/tickets/domain/usecases/materialize_recurring_receipts_usecase.dart';
import 'package:kesta_app/features/tickets/presentation/bloc/tickets_cubit.dart';
import 'package:kesta_app/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _AlwaysOnlineConnectivityService implements ConnectivityService {
  const _AlwaysOnlineConnectivityService();

  @override
  Future<bool> isOnline() async => true;

  @override
  Stream<bool> get onOnlineStatusChanged => const Stream<bool>.empty();
}

ReceiptEntity _buildReceipt({
  required String id,
  required String merchantName,
  required String categorySlug,
  required DateTime purchaseDate,
  required int totalCents,
  bool isRecurring = false,
  String? recurringSeriesId,
  int? recurringDay,
  bool isRecurringActive = false,
}) {
  return ReceiptEntity(
    id: id,
    merchantName: merchantName,
    categorySlug: categorySlug,
    categoryName: categoryLabelForSlug(categorySlug),
    purchaseDate: purchaseDate,
    totalCents: totalCents,
    currency: 'EUR',
    isDeductible: false,
    isRecurring: isRecurring,
    recurringSeriesId: recurringSeriesId,
    recurringDay: recurringDay,
    isRecurringActive: isRecurringActive,
    taxBreakdown: const <TaxBreakdownLine>[],
    items: <ReceiptLineItem>[
      ReceiptLineItem(
        id: '$id-itm-1',
        lineIndex: 1,
        rawName: merchantName,
        normalizedName: normalizeProductName(merchantName),
        quantity: 1,
        unitPriceCents: totalCents,
        weightKg: 0,
        pricePerKgCents: 0,
        totalPriceCents: totalCents,
      ),
    ],
  );
}

Finder _fieldByLabel(String label) => find.descendant(
  of: find.widgetWithText(DarkTextField, label),
  matching: find.byType(TextField),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('AC-01 — Presupuesto "Otros" (límite inicial, alias entertainment y edición)', () {
    test(
      'getBudgets() includes "other" with 10000 cents default, aggregates other + entertainment monthly spend, and persists edited limit',
      () async {
        // Arrange
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final DateTime now = DateTime.now();
        final DateTime thisMonthDay5 = DateTime(now.year, now.month, 5);
        final DateTime thisMonthDay10 = DateTime(now.year, now.month, 10);
        final DateTime lastMonthDay10 = DateTime(now.year, now.month - 1, 10);

        // Act — Initial budgets
        final Either<Failure, List<BudgetEntity>> initialRes =
            await repo.getBudgets();

        // Assert — Default "other" budget is 10000 cents (100,00 €)
        expect(initialRes.isRight(), isTrue);
        final List<BudgetEntity> initialBudgets = initialRes.getOrElse(
          (_) => <BudgetEntity>[],
        );
        final BudgetEntity initialOther = initialBudgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'other',
        );
        expect(initialOther.categoryLabel, 'Otros Gastos');
        expect(initialOther.monthlyLimitCents, 10000);
        expect(initialOther.currentSpentCents, 0);

        // Arrange — Receipts with 'other', alias 'entertainment', and a past-month 'other'
        await repo.saveVerifiedReceipt(
          _buildReceipt(
            id: 'rcp-other-1',
            merchantName: 'Papelería Centro',
            categorySlug: 'other',
            purchaseDate: thisMonthDay5,
            totalCents: 1500,
          ),
        );
        await repo.saveVerifiedReceipt(
          _buildReceipt(
            id: 'rcp-entertainment-alias',
            merchantName: 'Cine Imperial',
            categorySlug: 'entertainment',
            purchaseDate: thisMonthDay10,
            totalCents: 2500,
          ),
        );
        await repo.saveVerifiedReceipt(
          _buildReceipt(
            id: 'rcp-other-prev-month',
            merchantName: 'Regalo Mes Pasado',
            categorySlug: 'other',
            purchaseDate: lastMonthDay10,
            totalCents: 3000,
          ),
        );

        // Act — Fetch monthly budgets and edit 'other' limit
        final Either<Failure, List<BudgetEntity>> spentRes =
            await repo.getBudgets();
        final Either<Failure, List<BudgetEntity>> upsertRes =
            await repo.upsertBudget(
              categorySlug: 'other',
              monthlyLimitCents: 20000,
              alertThresholdPercent: 75,
            );

        // Assert — Monthly spend sums 'other' + 'entertainment' (excludes last month)
        expect(spentRes.isRight(), isTrue);
        final List<BudgetEntity> spentBudgets = spentRes.getOrElse(
          (_) => <BudgetEntity>[],
        );
        final BudgetEntity otherAfterSpend = spentBudgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'other',
        );
        final BudgetEntity globalAfterSpend = spentBudgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'global',
        );
        expect(otherAfterSpend.currentSpentCents, 4000);
        expect(globalAfterSpend.currentSpentCents, 4000);

        // Assert — Updated limit & threshold are reflected immediately
        expect(upsertRes.isRight(), isTrue);
        final List<BudgetEntity> updatedBudgets = upsertRes.getOrElse(
          (_) => <BudgetEntity>[],
        );
        final BudgetEntity updatedOther = updatedBudgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'other',
        );
        expect(updatedOther.monthlyLimitCents, 20000);
        expect(updatedOther.alertThresholdPercent, 75);
        expect(updatedOther.currentSpentCents, 4000);

        // Assert — Persisted limit survives disk hydration
        final LocalMemoryTicketRepository hydratedRepo =
            LocalMemoryTicketRepository(useSeedData: false);
        await hydratedRepo.hydrateFromDisk();
        final Either<Failure, List<BudgetEntity>> hydratedRes =
            await hydratedRepo.getBudgets();
        final BudgetEntity persistedOther = hydratedRes
            .getOrElse((_) => <BudgetEntity>[])
            .firstWhere((BudgetEntity b) => b.categorySlug == 'other');
        expect(persistedOther.monthlyLimitCents, 20000);
        expect(persistedOther.alertThresholdPercent, 75);
        expect(persistedOther.currentSpentCents, 4000);
      },
    );
  });

  group('AC-02 — Alta de gasto recurrente (Netflix 20 €/mes)', () {
    test(
      'upsertRecurringExpense registers current-month receipt across receipts, budgets, analytics, BuildRecurringSeriesUseCase and TicketsCubit',
      () async {
        // Arrange
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(
          repo,
          connectivityService: const _AlwaysOnlineConnectivityService(),
        );
        addTearDown(cubit.close);
        const BuildRecurringSeriesUseCase buildSeries =
            BuildRecurringSeriesUseCase();
        final DateTime now = DateTime.now();

        // Act
        final Either<Failure, ReceiptEntity> createRes =
            await repo.upsertRecurringExpense(
              merchantName: 'Netflix',
              categorySlug: 'services',
              amountCents: 2000,
              dayOfMonth: 5,
              isDeductible: false,
            );
        await cubit.initialize();

        // Assert — Created occurrence
        expect(createRes.isRight(), isTrue);
        final ReceiptEntity created = createRes.getOrElse(
          (_) => throw StateError('Expected Right<ReceiptEntity>'),
        );
        expect(created.merchantName, 'Netflix');
        expect(created.categorySlug, 'services');
        expect(created.totalCents, 2000);
        expect(created.purchaseDate.year, now.year);
        expect(created.purchaseDate.month, now.month);
        expect(created.purchaseDate.day, 5);
        expect(created.isRecurring, isTrue);
        expect(created.isRecurringActive, isTrue);
        expect(created.recurringDay, 5);
        expect(created.recurringSeriesId, isNotNull);
        expect(created.recurringSeriesId, isNotEmpty);

        // Assert — Appears in getReceipts()
        final List<ReceiptEntity> receipts = (await repo.getReceipts())
            .getOrElse((_) => <ReceiptEntity>[]);
        expect(receipts, hasLength(1));
        expect(receipts.first.id, created.id);

        // Assert — Appears in getBudgets() (global + category)
        final List<BudgetEntity> budgets = (await repo.getBudgets()).getOrElse(
          (_) => <BudgetEntity>[],
        );
        final BudgetEntity globalBudget = budgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'global',
        );
        final BudgetEntity servicesBudget = budgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'services',
        );
        expect(globalBudget.currentSpentCents, 2000);
        expect(servicesBudget.currentSpentCents, 2000);

        // Assert — Appears in getAnalyticsSummary()
        final AnalyticsSummary summary =
            (await repo.getAnalyticsSummary(AnalyticsPeriod.month)).getOrElse(
              (_) => throw StateError('Expected Right<AnalyticsSummary>'),
            );
        expect(summary.ticketCount, 1);
        expect(summary.totalSpentCents, 2000);
        expect(summary.categorySeries, hasLength(1));
        expect(summary.categorySeries.first.categorySlug, 'services');
        expect(summary.categorySeries.first.totalCents, 2000);

        // Assert — Appears in BuildRecurringSeriesUseCase and TicketsCubit.state.recurringSeries
        final List<RecurringExpenseEntity> computedSeries = buildSeries(
          receipts,
        );
        expect(computedSeries, hasLength(1));
        expect(computedSeries.first.seriesId, created.recurringSeriesId);
        expect(computedSeries.first.merchantName, 'Netflix');
        expect(computedSeries.first.amountCents, 2000);
        expect(computedSeries.first.dayOfMonth, 5);
        expect(computedSeries.first.isActive, isTrue);
        expect(computedSeries.first.occurrenceCount, 1);

        expect(cubit.state.recurringSeries, equals(computedSeries));
      },
    );
  });

  group('AC-03 — Materialización mensual automática, clamping fin de mes y anti-duplicados', () {
    test(
      'MaterializeRecurringReceiptsUseCase generates 2026-02-28 (clamped) and 2026-03-31 from 2026-01-31 and is idempotent',
      () {
        // Arrange
        const MaterializeRecurringReceiptsUseCase useCase =
            MaterializeRecurringReceiptsUseCase();
        final ReceiptEntity janReceipt = _buildReceipt(
          id: 'rcp-rec-series-jan31-2026-01',
          merchantName: 'Alquiler',
          categorySlug: 'services',
          purchaseDate: DateTime(2026, 1, 31),
          totalCents: 85000,
          isRecurring: true,
          recurringSeriesId: 'series-jan31',
          recurringDay: 31,
          isRecurringActive: true,
        );
        final DateTime targetNow = DateTime(2026, 3, 15);

        // Act
        final List<ReceiptEntity> generated = useCase(
          receipts: <ReceiptEntity>[janReceipt],
          now: targetNow,
        );
        final List<ReceiptEntity> secondRun = useCase(
          receipts: <ReceiptEntity>[janReceipt, ...generated],
          now: targetNow,
        );

        // Assert
        expect(generated, hasLength(2));
        expect(generated[0].purchaseDate, DateTime(2026, 2, 28));
        expect(generated[0].recurringDay, 31);
        expect(generated[0].recurringSeriesId, 'series-jan31');
        expect(generated[1].purchaseDate, DateTime(2026, 3, 31));
        expect(generated[1].recurringDay, 31);
        expect(generated[1].recurringSeriesId, 'series-jan31');
        expect(secondRun, isEmpty);
      },
    );

    test(
      'LocalMemoryTicketRepository.materializeRecurringReceipts clamps Feb 28, restores Mar 31, and prevents duplicates',
      () async {
        // Arrange
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final Either<Failure, ReceiptEntity> seedRes =
            await repo.upsertRecurringExpense(
              merchantName: 'Gimnasio',
              categorySlug: 'health',
              amountCents: 4500,
              dayOfMonth: 31,
              isDeductible: false,
              referenceNow: DateTime(2026, 1, 31),
            );
        expect(seedRes.isRight(), isTrue);
        final ReceiptEntity janReceipt = seedRes.getOrElse(
          (_) => throw StateError('Expected Right<ReceiptEntity>'),
        );
        expect(janReceipt.purchaseDate, DateTime(2026, 1, 31));

        // Act — First materialization at 2026-03-15
        final Either<Failure, List<ReceiptEntity>> firstMat =
            await repo.materializeRecurringReceipts(
              now: DateTime(2026, 3, 15),
            );
        // Act — Repeated materialization in the same month
        final Either<Failure, List<ReceiptEntity>> secondMat =
            await repo.materializeRecurringReceipts(
              now: DateTime(2026, 3, 15),
            );
        final Either<Failure, List<ReceiptEntity>> thirdMat =
            await repo.materializeRecurringReceipts(
              now: DateTime(2026, 3, 29),
            );

        // Assert
        expect(firstMat.isRight(), isTrue);
        final List<ReceiptEntity> created = firstMat.getOrElse(
          (_) => <ReceiptEntity>[],
        );
        expect(created, hasLength(2));
        expect(created.map((ReceiptEntity r) => r.isoDate).toList(), <String>[
          '2026-02-28',
          '2026-03-31',
        ]);
        expect(created[0].recurringDay, 31);
        expect(created[1].recurringDay, 31);

        expect(secondMat.isRight(), isTrue);
        expect(secondMat.getOrElse((_) => <ReceiptEntity>[]), isEmpty);
        expect(thirdMat.isRight(), isTrue);
        expect(thirdMat.getOrElse((_) => <ReceiptEntity>[]), isEmpty);

        final List<ReceiptEntity> allReceipts = (await repo.getReceipts())
            .getOrElse((_) => <ReceiptEntity>[]);
        expect(allReceipts, hasLength(3));
        expect(
          allReceipts.map((ReceiptEntity r) => r.isoDate).toList(),
          <String>['2026-03-31', '2026-02-28', '2026-01-31'],
        );
      },
    );
  });

  group('AC-04 — Pausar y reactivar serie recurrente', () {
    test(
      'setRecurringSeriesActive(false) preserves past occurrences and blocks future months; reactivating resumes materialization',
      () async {
        // Arrange — Use dates anchored to DateTime.now() so reactivation's internal
        // materializeRecurringReceipts() call is 100% deterministic.
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final DateTime now = DateTime.now();
        final DateTime twoMonthsAgo = DateTime(now.year, now.month - 2, 10);
        final DateTime oneMonthAgo = DateTime(now.year, now.month - 1, 15);
        final DateTime nextMonth = DateTime(now.year, now.month + 1, 15);

        final ReceiptEntity firstOcc = (await repo.upsertRecurringExpense(
          merchantName: 'Spotify',
          categorySlug: 'other',
          amountCents: 1099,
          dayOfMonth: 10,
          isDeductible: false,
          referenceNow: twoMonthsAgo,
        )).getOrElse((_) => throw StateError('Expected Right<ReceiptEntity>'));
        final String seriesId = firstOcc.recurringSeriesId!;

        // Materialize one past month before pausing -> 2 historical occurrences
        final List<ReceiptEntity> prePauseMat =
            (await repo.materializeRecurringReceipts(now: oneMonthAgo))
                .getOrElse((_) => <ReceiptEntity>[]);
        expect(prePauseMat, hasLength(1));

        // Act — Pause series
        final Either<Failure, void> pauseRes = await repo
            .setRecurringSeriesActive(seriesId: seriesId, isActive: false);
        final List<ReceiptEntity> whilePausedCurrent =
            (await repo.materializeRecurringReceipts(now: now)).getOrElse(
              (_) => <ReceiptEntity>[],
            );
        final List<ReceiptEntity> whilePausedFuture =
            (await repo.materializeRecurringReceipts(now: nextMonth)).getOrElse(
              (_) => <ReceiptEntity>[],
            );

        // Assert — Past occurrences preserved, no future occurrences generated
        expect(pauseRes.isRight(), isTrue);
        expect(whilePausedCurrent, isEmpty);
        expect(whilePausedFuture, isEmpty);

        final List<ReceiptEntity> receiptsWhilePaused =
            (await repo.getReceipts()).getOrElse((_) => <ReceiptEntity>[]);
        expect(receiptsWhilePaused, hasLength(2));
        expect(
          receiptsWhilePaused.every((ReceiptEntity r) => !r.isRecurringActive),
          isTrue,
        );

        // Act — Reactivate series (internally materializes current month) + materialize next month
        final Either<Failure, void> resumeRes = await repo
            .setRecurringSeriesActive(seriesId: seriesId, isActive: true);
        final List<ReceiptEntity> afterResumeReceipts =
            (await repo.getReceipts()).getOrElse((_) => <ReceiptEntity>[]);
        final List<ReceiptEntity> nextMonthMat =
            (await repo.materializeRecurringReceipts(now: nextMonth)).getOrElse(
              (_) => <ReceiptEntity>[],
            );

        // Assert — Current month materialized on resume, next month materialized afterwards
        expect(resumeRes.isRight(), isTrue);
        expect(afterResumeReceipts, hasLength(3));
        expect(
          afterResumeReceipts.any(
            (ReceiptEntity r) =>
                r.purchaseDate.year == now.year &&
                r.purchaseDate.month == now.month,
          ),
          isTrue,
        );
        expect(nextMonthMat, hasLength(1));
        expect(nextMonthMat.first.purchaseDate.year, nextMonth.year);
        expect(nextMonthMat.first.purchaseDate.month, nextMonth.month);

        final List<ReceiptEntity> finalReceipts = (await repo.getReceipts())
            .getOrElse((_) => <ReceiptEntity>[]);
        expect(finalReceipts, hasLength(4));
      },
    );
  });

  group('AC-05 — Edición sin alterar el pasado', () {
    test(
      'Editing amount/name of a recurring series in a new month updates/creates current month without mutating past months',
      () async {
        // Arrange — Create in Jan 2026 and materialize Feb 2026
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final ReceiptEntity jan = (await repo.upsertRecurringExpense(
          merchantName: 'Netflix Estándar',
          categorySlug: 'services',
          amountCents: 1500,
          dayOfMonth: 15,
          isDeductible: false,
          referenceNow: DateTime(2026, 1, 15),
        )).getOrElse((_) => throw StateError('Expected Right<ReceiptEntity>'));
        final String seriesId = jan.recurringSeriesId!;

        await repo.materializeRecurringReceipts(now: DateTime(2026, 2, 20));

        // Act — Edit series in March 2026 (creates March with new price/name)
        final Either<Failure, ReceiptEntity> marCreateRes =
            await repo.upsertRecurringExpense(
              seriesId: seriesId,
              merchantName: 'Netflix Premium',
              categorySlug: 'services',
              amountCents: 2000,
              dayOfMonth: 15,
              isDeductible: true,
              referenceNow: DateTime(2026, 3, 10),
            );

        // Assert — March created with new values, Jan & Feb untouched
        expect(marCreateRes.isRight(), isTrue);
        List<ReceiptEntity> receipts = (await repo.getReceipts()).getOrElse(
          (_) => <ReceiptEntity>[],
        );
        expect(receipts, hasLength(3));

        ReceiptEntity byMonth(int month) => receipts.firstWhere(
          (ReceiptEntity r) =>
              r.purchaseDate.year == 2026 && r.purchaseDate.month == month,
        );

        expect(byMonth(1).merchantName, 'Netflix Estándar');
        expect(byMonth(1).totalCents, 1500);
        expect(byMonth(2).merchantName, 'Netflix Estándar');
        expect(byMonth(2).totalCents, 1500);
        expect(byMonth(3).merchantName, 'Netflix Premium');
        expect(byMonth(3).totalCents, 2000);
        expect(byMonth(3).isDeductible, isTrue);

        // Act — Edit again within the same March month (updates March in-place, no duplicate)
        final Either<Failure, ReceiptEntity> marUpdateRes =
            await repo.upsertRecurringExpense(
              seriesId: seriesId,
              merchantName: 'Netflix Ultra',
              categorySlug: 'services',
              amountCents: 2500,
              dayOfMonth: 15,
              isDeductible: true,
              referenceNow: DateTime(2026, 3, 22),
            );
        // Materialize April to confirm future occurrences inherit updated values
        await repo.materializeRecurringReceipts(now: DateTime(2026, 4, 15));

        // Assert
        expect(marUpdateRes.isRight(), isTrue);
        receipts = (await repo.getReceipts()).getOrElse(
          (_) => <ReceiptEntity>[],
        );
        expect(receipts, hasLength(4));

        expect(byMonth(1).merchantName, 'Netflix Estándar');
        expect(byMonth(1).totalCents, 1500);
        expect(byMonth(2).merchantName, 'Netflix Estándar');
        expect(byMonth(2).totalCents, 1500);
        expect(byMonth(3).merchantName, 'Netflix Ultra');
        expect(byMonth(3).totalCents, 2500);
        expect(byMonth(4).merchantName, 'Netflix Ultra');
        expect(byMonth(4).totalCents, 2500);
      },
    );
  });

  group('Widget Tests — S09 Budgets, S12 Recurring Expenses & S04 Review Ticket', () {
    testWidgets(
      'S09 BudgetsScreen renders the "Otros Gastos" budget card with 100,00 € default limit',
      (WidgetTester tester) async {
        // Arrange
        tester.view.physicalSize = const Size(430, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(
          repo,
          connectivityService: const _AlwaysOnlineConnectivityService(),
        );
        addTearDown(cubit.close);
        await cubit.initialize();

        // Act
        await tester.pumpWidget(
          KestaApp(cubit: cubit, initialLocation: '/budgets'),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Otros Gastos'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('Otros Gastos'), findsOneWidget);
        expect(find.text('0,00 € de 100,00 €'), findsAtLeastNWidgets(1));
        expect(
          find.byTooltip('Editar límite de Otros Gastos'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S12 RecurringExpensesScreen renders empty state and after adding Netflix 20 € displays monthly total and series card with switch',
      (WidgetTester tester) async {
        // Arrange
        tester.view.physicalSize = const Size(430, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(
          repo,
          connectivityService: const _AlwaysOnlineConnectivityService(),
        );
        addTearDown(cubit.close);
        await cubit.initialize();

        // Act — Render empty state
        await tester.pumpWidget(
          KestaApp(cubit: cubit, initialLocation: '/recurring'),
        );
        await tester.pumpAndSettle();

        // Assert — Empty state
        expect(find.text('Gastos Recurrentes'), findsOneWidget);
        expect(find.text('Sin gastos recurrentes'), findsOneWidget);
        expect(find.text('0,00 €'), findsOneWidget);
        expect(find.text('Sin gastos activos'), findsOneWidget);

        // Act — Create Netflix 20 € through the S12 form dialog
        await tester.tap(find.text('Añadir gasto fijo'));
        await tester.pumpAndSettle();

        await tester.enterText(_fieldByLabel('Nombre del gasto'), 'Netflix');
        await tester.enterText(_fieldByLabel('Importe mensual (€)'), '20');
        await tester.enterText(_fieldByLabel('Día de cobro (1-31)'), '5');
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();

        // Assert — Populated state with monthly total and switch
        expect(find.text('Sin gastos recurrentes'), findsNothing);
        expect(find.text('Netflix'), findsOneWidget);
        expect(find.text('Total mensual fijo'), findsOneWidget);
        expect(find.text('20,00 €'), findsNWidgets(2));
        expect(find.text('1 gasto activo'), findsOneWidget);
        expect(find.text('Se registra el día 5 de cada mes'), findsOneWidget);

        final Finder switchFinder = find.byType(Switch);
        expect(switchFinder, findsOneWidget);
        expect(tester.widget<Switch>(switchFinder).value, isTrue);

        // Act — Pause series via the Switch
        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        // Assert — Series paused and monthly total drops to 0,00 €
        expect(tester.widget<Switch>(switchFinder).value, isFalse);
        expect(find.text('Sin gastos activos'), findsOneWidget);
        expect(find.text('0,00 €'), findsOneWidget);
        expect(find.text('Pausado · Día 5 de cada mes'), findsOneWidget);
      },
    );

    testWidgets(
      'S04 ReviewTicketScreen shows monthly recurring switch and updates activeDraft.isRecurring',
      (WidgetTester tester) async {
        // Arrange
        tester.view.physicalSize = const Size(430, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(
          repo,
          connectivityService: const _AlwaysOnlineConnectivityService(),
        );
        addTearDown(cubit.close);
        await cubit.initialize();
        cubit.startManualReceiptDraft();

        expect(cubit.state.activeDraft, isNotNull);
        expect(cubit.state.activeDraft!.isRecurring, isFalse);

        // Act — Render S04
        await tester.pumpWidget(
          KestaApp(cubit: cubit, initialLocation: '/tickets/review'),
        );
        await tester.pumpAndSettle();

        final Finder recurringSwitchTile = find.widgetWithText(
          SwitchListTile,
          'Gasto recurrente mensual',
        );
        expect(recurringSwitchTile, findsOneWidget);
        expect(
          tester.widget<SwitchListTile>(recurringSwitchTile).value,
          isFalse,
        );

        // Act — Toggle switch ON
        await tester.ensureVisible(recurringSwitchTile);
        await tester.tap(recurringSwitchTile);
        await tester.pumpAndSettle();

        // Assert — activeDraft.isRecurring is now true
        expect(cubit.state.activeDraft!.isRecurring, isTrue);
        expect(cubit.state.activeDraft!.isRecurringActive, isTrue);
        expect(
          cubit.state.activeDraft!.recurringDay,
          cubit.state.activeDraft!.purchaseDate.day,
        );
        expect(
          tester.widget<SwitchListTile>(recurringSwitchTile).value,
          isTrue,
        );

        // Act — Toggle switch OFF
        await tester.tap(recurringSwitchTile);
        await tester.pumpAndSettle();

        // Assert — activeDraft.isRecurring is back to false
        expect(cubit.state.activeDraft!.isRecurring, isFalse);
        expect(cubit.state.activeDraft!.isRecurringActive, isFalse);
        expect(
          tester.widget<SwitchListTile>(recurringSwitchTile).value,
          isFalse,
        );
      },
    );
  });
}
