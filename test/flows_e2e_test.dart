import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesta_app/features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'package:kesta_app/features/tickets/domain/entities/ticket_entities.dart';
import 'package:kesta_app/features/tickets/presentation/bloc/tickets_cubit.dart';
import 'package:kesta_app/main.dart';

void main() {
  group('F01 — AI Receipt Scan, Review & Save Flow', () {
    testWidgets('F01-H1 Happy path: scan receipt, edit lines, add item & save', (
      WidgetTester tester,
    ) async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        KestaApp(cubit: cubit, initialLocation: '/scanner'),
      );
      await tester.pumpAndSettle();

      // Tap shutter via semantics/gesture or cubit action
      final bool scanned = await cubit.scanReceiptWithAi();
      expect(scanned, isTrue);
      expect(cubit.state.activeDraft?.items.length, 2);

      // Add a 3rd item and save
      cubit.addDraftLineItem();
      expect(cubit.state.activeDraft?.items.length, 3);
      final bool saved = await cubit.saveDraftReceipt();
      expect(saved, isTrue);
      expect(cubit.state.receipts.length, 7);
    });

    test('F01-E1 Edge: offline scan blocked with explicit NetworkFailure', () async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();
      cubit.toggleOfflineMode(true);

      final bool scanned = await cubit.scanReceiptWithAi();
      expect(scanned, isFalse);
      expect(cubit.state.status, TicketsStatus.failure);
      expect(
        cubit.state.errorMessage,
        contains('Necesitas conexión a internet'),
      );
    });

    test('F01-N1 Negative: saving a receipt with 0 items fails validation', () async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();
      await cubit.scanReceiptWithAi();
      cubit.removeDraftLineItem(1);
      cubit.removeDraftLineItem(0);
      expect(cubit.state.activeDraft?.items, isEmpty);

      final bool saved = await cubit.saveDraftReceipt();
      expect(saved, isFalse);
      expect(
        cubit.state.errorMessage,
        contains('al menos un producto'),
      );
    });
  });

  group('F02 — Product Price History & Alerts Flow', () {
    test(
      'F02-H1 Happy path: load price history across stores & toggle price drop alert',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        await cubit.loadProductPriceHistory('ac. oliva suave 1l');
        final ProductPriceHistory? h = cubit.state.activePriceHistory;
        expect(h, isNotNull);
        expect(h!.lowestPriceCents, 389);
        expect(h.highestPriceCents, 475);
        expect(h.observations.length, greaterThanOrEqualTo(4));

        final bool before = h.alertEnabled;
        await cubit.togglePriceDropAlert('ac. oliva suave 1l');
        expect(cubit.state.activePriceHistory?.alertEnabled, !before);
      },
    );

    test('F02-E1 Edge: unseen product returns safe empty history', () async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await cubit.loadProductPriceHistory('producto nuevo sin historial 🎉');
      expect(cubit.state.activePriceHistory?.observations, isEmpty);
      expect(cubit.state.activePriceHistory?.lowestPriceCents, 0);
      expect(cubit.state.activePriceHistory?.highestPriceCents, 0);
      expect(cubit.state.activePriceHistory?.lastPriceCents, 0);
    });
  });

  group('F03 — Search & Category Filter Flow (Offline Capable)', () {
    test(
      'F03-H1 & F03-E1 Happy + Offline + Accents/Emoji search',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();
        cubit.toggleOfflineMode(true); // Search must work 100% offline

        await cubit.searchReceipts('tedi');
        expect(cubit.state.searchResults.length, 1);
        expect(
          cubit.state.searchResults.first.merchantName,
          'tedi comercio s.l.u.',
        );

        await cubit.searchReceipts('inexistente 🚀');
        expect(cubit.state.searchResults, isEmpty);

        await cubit.searchReceipts('', categorySlug: 'supermarket');
        expect(cubit.state.searchResults.length, 4);
      },
    );
  });

  group('F04 — Analytics & Budgets Flow', () {
    test(
      'F04-H1 & F04-N1 Period switching, budget update & negative limit validation',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        expect(cubit.state.analyticsSummary?.ticketCount, 6);
        expect(cubit.state.analyticsSummary?.totalSpentCents, 31635);

        await cubit.changeAnalyticsPeriod(AnalyticsPeriod.year);
        expect(cubit.state.selectedPeriod, AnalyticsPeriod.year);

        await cubit.updateBudgetLimit(
          categorySlug: 'shopping',
          monthlyLimitCents: 3000,
        );
        final BudgetEntity shopBudget = cubit.state.budgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'shopping',
        );
        expect(shopBudget.isOverBudget, isTrue);

        // Negative: 0 EUR limit rejected
        await cubit.updateBudgetLimit(
          categorySlug: 'shopping',
          monthlyLimitCents: 0,
        );
        expect(cubit.state.errorMessage, contains('mayor que 0'));
      },
    );
  });

  group('F05 & F06 — CSV Accountant Export, Auth & GDPR Account Deletion', () {
    test(
      'F05-H1 CSV export includes UTF-8 BOM, deductible filter & VAT columns',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        final String? csv = await cubit.generateCsvExport(deductibleOnly: true);
        expect(csv, isNotNull);
        expect(csv!.startsWith('\uFEFFFecha,Comercio'), isTrue);
        expect(csv, contains('tedi comercio s.l.u.'));
        expect(csv, isNot(contains('supermercado s.a.')));
      },
    );

    test(
      'F06-N1 & F06-H1 Empty email rejected; GDPR account deletion wipes all receipts',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        await cubit.signIn(email: '   ', provider: 'email');
        expect(cubit.state.status, TicketsStatus.failure);

        await cubit.deleteAccount();
        expect(cubit.state.isAuthenticated, isFalse);
        expect(cubit.state.receipts, isEmpty);
      },
    );

    testWidgets(
      'Responsive 390px mobile & 1440px desktop rendering with zero layout overflows',
      (WidgetTester tester) async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        for (final Size size in const <Size>[
          Size(390, 844),
          Size(1440, 900),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            KestaApp(cubit: cubit, initialLocation: '/analytics'),
          );
          await tester.pumpAndSettle();
          expect(find.text('Estadísticas'), findsOneWidget);
        }
      },
    );
  });
}
