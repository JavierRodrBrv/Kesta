import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:kesta_app/app/router/app_router.dart';
import 'package:kesta_app/core/error/error_mapper.dart';
import 'package:kesta_app/core/error/failures.dart';
import 'package:kesta_app/core/localization/error_localizer.dart';
import 'package:kesta_app/core/localization/l10n_extension.dart';
import 'package:kesta_app/core/network/connectivity_service.dart';
import 'package:kesta_app/core/widgets/kesta_primitives.dart';
import 'package:kesta_app/features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'package:kesta_app/features/tickets/domain/entities/ticket_entities.dart';
import 'package:kesta_app/features/tickets/presentation/bloc/tickets_cubit.dart';
import 'package:kesta_app/features/tickets/presentation/screens/s08_price_history_screen.dart';
import 'package:kesta_app/features/tickets/presentation/widgets/ai_scanning_modal.dart';
import 'package:kesta_app/l10n/app_localizations_en.dart';
import 'package:kesta_app/l10n/app_localizations_es.dart';
import 'package:kesta_app/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder _fieldByLabel(String label) => find.descendant(
  of: find.widgetWithText(DarkTextField, label),
  matching: find.byType(TextField),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('F01 — S04 Manual Ticket Entry & Bidirectional Recalculation', () {
    testWidgets(
      'Exact user bug regression: manual draft edits save without tapping Recalcular',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();
        cubit.startManualReceiptDraft();

        await tester.pumpWidget(
          KestaApp(cubit: cubit, initialLocation: '/tickets/review'),
        );
        await tester.pumpAndSettle();

        await tester.enterText(_fieldByLabel('Comercio'), 'Carnicería Paco');
        await tester.pump();

        await tester.enterText(_fieldByLabel('Nombre'), 'carne');
        await tester.pump();

        await tester.ensureVisible(_fieldByLabel('Precio total'));
        await tester.enterText(_fieldByLabel('Precio total'), '15');
        await tester.pump();

        // Save directly WITHOUT pressing "Recalcular"
        await tester.tap(find.byIcon(Icons.check_rounded));
        await tester.pumpAndSettle();

        expect(cubit.state.receipts, hasLength(1));
        final ReceiptEntity saved = cubit.state.receipts.first;
        expect(saved.merchantName, 'Carnicería Paco');
        expect(saved.items, hasLength(1));
        expect(saved.items.first.rawName, 'carne');
        expect(saved.items.first.normalizedName, 'carne');
        expect(saved.items.first.rawName, isNot('Producto 1'));
        expect(saved.items.first.totalPriceCents, 1500);
        expect(saved.totalCents, 1500);
        expect(saved.totalCents, isNot(100));
      },
    );

    testWidgets(
      'Decimal comma, bidirectional quantity*unit recalculation, add and delete line',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();
        cubit.startManualReceiptDraft();

        await tester.pumpWidget(
          KestaApp(cubit: cubit, initialLocation: '/tickets/review'),
        );
        await tester.pumpAndSettle();

        // 1. Decimal comma in Precio total -> 1550 cents
        await tester.enterText(_fieldByLabel('Precio total'), '15,50');
        await tester.pump();
        expect(cubit.state.activeDraft?.items.first.totalPriceCents, 1550);
        expect(cubit.state.activeDraft?.totalCents, 1550);

        // 2. Quantity = 2 and Unit price = 3,25 -> 650 cents
        await tester.enterText(_fieldByLabel('Cantidad'), '2');
        await tester.pump();
        await tester.enterText(_fieldByLabel('Precio unitario'), '3,25');
        await tester.pump();
        expect(cubit.state.activeDraft?.items.first.totalPriceCents, 650);
        expect(cubit.state.activeDraft?.totalCents, 650);

        // 3. Add a 2nd line item -> total becomes 650 + 100 = 750 cents
        await tester.tap(find.text('Añadir'));
        await tester.pumpAndSettle();
        expect(cubit.state.activeDraft?.items, hasLength(2));
        expect(cubit.state.activeDraft?.totalCents, 750);

        // 4. Delete the 2nd line item -> back to 1 item and 650 cents
        final Finder deleteSecond = find.byTooltip('Eliminar producto #2');
        await tester.ensureVisible(deleteSecond);
        await tester.tap(deleteSecond);
        await tester.pumpAndSettle();
        expect(cubit.state.activeDraft?.items, hasLength(1));
        expect(cubit.state.activeDraft?.totalCents, 650);
      },
    );
  });

  group('F02 — Safe Navigation S05 -> S08 with % and /', () {
    testWidgets(
      'Product name with % and / navigates to PriceHistoryScreen without GoRouter errors',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        const String trickyProduct = 'Leche 0% MG / Pack';
        final ReceiptEntity receipt = ReceiptEntity(
          id: 'rcp-special-chars',
          merchantName: 'Supermercado Central',
          categorySlug: 'supermarket',
          categoryName: 'Supermercado',
          purchaseDate: DateTime(2026, 11, 20),
          totalCents: 185,
          currency: 'EUR',
          isDeductible: false,
          taxBreakdown: const <TaxBreakdownLine>[],
          items: <ReceiptLineItem>[
            ReceiptLineItem(
              id: 'itm-special-1',
              lineIndex: 1,
              rawName: trickyProduct,
              normalizedName: normalizeProductName(trickyProduct),
              quantity: 1,
              unitPriceCents: 185,
              weightKg: 0,
              pricePerKgCents: 0,
              totalPriceCents: 185,
            ),
          ],
        );
        await repo.saveVerifiedReceipt(receipt);

        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        await tester.pumpWidget(
          KestaApp(
            cubit: cubit,
            initialLocation: '/tickets/${receipt.id}',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(trickyProduct), findsOneWidget);
        await tester.tap(find.text(trickyProduct));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(PriceHistoryScreen), findsOneWidget);
        expect(find.text('Comparador de Precios'), findsOneWidget);
        expect(
          cubit.state.activePriceHistory?.normalizedName,
          normalizeProductName(trickyProduct),
        );
        expect(cubit.state.activePriceHistory?.observations, hasLength(1));
        expect(cubit.state.activePriceHistory?.lowestPriceCents, 185);
      },
    );
  });

  group('F04 — Monthly Budgets Filtering & Alert Threshold Persistence', () {
    test(
      'Last month receipt does not count toward current month budget and threshold 70 persists',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final DateTime now = DateTime.now();
        final DateTime lastMonth = DateTime(now.year, now.month - 1, 15);
        final DateTime thisMonth = DateTime(now.year, now.month, 1);

        await repo.saveVerifiedReceipt(
          ReceiptEntity(
            id: 'rcp-last-month',
            merchantName: 'Super Pasado',
            categorySlug: 'supermarket',
            categoryName: 'Supermercado',
            purchaseDate: lastMonth,
            totalCents: 5000,
            currency: 'EUR',
            isDeductible: false,
            taxBreakdown: const <TaxBreakdownLine>[],
            items: const <ReceiptLineItem>[
              ReceiptLineItem(
                id: 'itm-lm-1',
                lineIndex: 1,
                rawName: 'Compra mes pasado',
                normalizedName: 'compra mes pasado',
                quantity: 1,
                unitPriceCents: 5000,
                weightKg: 0,
                pricePerKgCents: 0,
                totalPriceCents: 5000,
              ),
            ],
          ),
        );

        await repo.saveVerifiedReceipt(
          ReceiptEntity(
            id: 'rcp-this-month',
            merchantName: 'Super Actual',
            categorySlug: 'supermarket',
            categoryName: 'Supermercado',
            purchaseDate: thisMonth,
            totalCents: 2500,
            currency: 'EUR',
            isDeductible: false,
            taxBreakdown: const <TaxBreakdownLine>[],
            items: const <ReceiptLineItem>[
              ReceiptLineItem(
                id: 'itm-tm-1',
                lineIndex: 1,
                rawName: 'Compra mes actual',
                normalizedName: 'compra mes actual',
                quantity: 1,
                unitPriceCents: 2500,
                weightKg: 0,
                pricePerKgCents: 0,
                totalPriceCents: 2500,
              ),
            ],
          ),
        );

        final Either<Failure, List<BudgetEntity>> upsertRes =
            await repo.upsertBudget(
              categorySlug: 'supermarket',
              monthlyLimitCents: 10000,
              alertThresholdPercent: 70,
            );
        expect(upsertRes.isRight(), isTrue);

        final List<BudgetEntity> budgets = upsertRes.getOrElse(
          (_) => <BudgetEntity>[],
        );
        final BudgetEntity superBudget = budgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'supermarket',
        );
        final BudgetEntity globalBudget = budgets.firstWhere(
          (BudgetEntity b) => b.categorySlug == 'global',
        );

        expect(superBudget.currentSpentCents, 2500);
        expect(globalBudget.currentSpentCents, 2500);
        expect(superBudget.monthlyLimitCents, 10000);
        expect(superBudget.alertThresholdPercent, 70);
        expect(superBudget.alertThresholdPercent, isNot(80));
      },
    );
  });

  group('F05 — Safe CSV Export (Formula Injection, Quotes, Currency & Non-Negative Base)', () {
    test(
      'Escapes formula-prefixed merchant with quotes, includes Divisa column and clamps base >= 0',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        await repo.saveVerifiedReceipt(
          ReceiptEntity(
            id: 'rcp-csv-sec',
            merchantName: '=CMD|Mercadona "Sur"',
            categorySlug: 'supermarket',
            categoryName: 'Supermercado',
            purchaseDate: DateTime(2026, 11, 20),
            totalCents: 1000,
            currency: 'EUR',
            isDeductible: true,
            taxBreakdown: const <TaxBreakdownLine>[
              // VAT larger than total to ensure base is clamped to 0.00 (never negative)
              TaxBreakdownLine(
                ratePercent: 21,
                netCents: 0,
                vatCents: 1500,
                grossCents: 1000,
              ),
            ],
            items: const <ReceiptLineItem>[
              ReceiptLineItem(
                id: 'itm-csv-1',
                lineIndex: 1,
                rawName: 'Artículo prueba',
                normalizedName: 'articulo prueba',
                quantity: 1,
                unitPriceCents: 1000,
                weightKg: 0,
                pricePerKgCents: 0,
                totalPriceCents: 1000,
              ),
            ],
          ),
        );

        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();
        final String? csv = await cubit.generateCsvExport();

        expect(csv, isNotNull);
        final List<String> lines = csv!.trimRight().split('\n');
        expect(lines.first, contains('Divisa'));
        expect(
          lines.first,
          '\uFEFFFecha,Comercio,Categoria,Divisa,Deducible,Base_EUR,IVA_EUR,Total_EUR',
        );
        expect(lines, hasLength(2));
        final String dataRow = lines[1];
        expect(dataRow, contains('"\'=CMD|Mercadona ""Sur"""'));
        expect(dataRow, contains('"EUR"'));
        expect(dataRow, contains(',SI,0.00,15.00,10.00'));
        expect(dataRow, isNot(contains(',-')));
      },
    );
  });

  group('F06 — Session Isolation on Sign Out', () {
    test(
      'signOut clears selectedReceipt, analyticsSummary and activeDraft from TicketsState',
      () async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();
        cubit.startManualReceiptDraft();

        expect(cubit.state.isAuthenticated, isTrue);
        expect(cubit.state.selectedReceipt, isNotNull);
        expect(cubit.state.analyticsSummary, isNotNull);
        expect(cubit.state.activeDraft, isNotNull);

        await cubit.signOut();

        expect(cubit.state.isAuthenticated, isFalse);
        expect(cubit.state.selectedReceipt, isNull);
        expect(cubit.state.analyticsSummary, isNull);
        expect(cubit.state.activeDraft, isNull);
        expect(cubit.state.receipts, isEmpty);
      },
    );
  });

  group('DIA Receipt Weight/Price-per-kg, S08 Case-Insensitive Lookup & S04 Category Selector', () {
    test(
      'ReceiptLineItem.fromJson derives pricePerKgCents when weightKg and totalPriceCents are present',
      () {
        final ReceiptLineItem banana = ReceiptLineItem.fromJson(<String, dynamic>{
          'raw_name': 'BANANA',
          'normalized_name': 'BANANA',
          'quantity': 1,
          'unit_price_cents': 0,
          'weight_kg': 1.635,
          'price_per_kg_cents': 0,
          'total_price_cents': 188,
        });

        expect(banana.weightKg, 1.635);
        expect(banana.pricePerKgCents, 115);
        expect(banana.totalPriceCents, 188);
      },
    );

    testWidgets(
      'S08 displays price history even when passed uppercase product name from saved ticket',
      (WidgetTester tester) async {
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        await repo.saveVerifiedReceipt(
          ReceiptEntity(
            id: 'rcp-dia-1',
            merchantName: 'GRUPO DIA',
            categorySlug: 'supermarket',
            categoryName: 'Supermercado',
            purchaseDate: DateTime(2026, 11, 24),
            totalCents: 188,
            currency: 'EUR',
            isDeductible: false,
            taxBreakdown: const <TaxBreakdownLine>[],
            items: const <ReceiptLineItem>[
              ReceiptLineItem(
                id: 'itm-dia-1',
                lineIndex: 1,
                rawName: 'BANANA',
                normalizedName: 'BANANA',
                quantity: 1,
                unitPriceCents: 0,
                weightKg: 1.635,
                pricePerKgCents: 115,
                totalPriceCents: 188,
              ),
            ],
          ),
        );

        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        final GoRouter router = createAppRouter(
          initialLocation: '/products/history?name=BANANA',
        );

        await tester.pumpWidget(
          BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('No hay historial de precios disponible para este producto.'),
          findsNothing,
        );
        expect(find.text('GRUPO DIA'), findsOneWidget);
        expect(find.textContaining('1,15'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'S04 category selector allows choosing non-supermarket category for manual tickets',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();
        cubit.startManualReceiptDraft();

        await tester.pumpWidget(KestaApp(cubit: cubit, initialLocation: '/tickets/review'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(KestaDropdownField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restaurantes y Cafés').last);
        await tester.pumpAndSettle();

        expect(cubit.state.activeDraft?.categorySlug, 'restaurant');
        expect(cubit.state.activeDraft?.categoryName, 'Restaurantes y Cafés');
      },
    );

    testWidgets(
      'Editing existing ticket category from S05 -> S04 -> Save -> Back returns cleanly without Ticket no encontrado',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        await repo.signIn(email: 'tester@kesta.app', provider: 'email');
        await repo.saveVerifiedReceipt(
          ReceiptEntity(
            id: 'rcp-edit-cat-1',
            merchantName: 'Café Sol',
            categorySlug: 'supermarket',
            categoryName: 'Supermercado',
            purchaseDate: DateTime(2026, 11, 24),
            totalCents: 450,
            currency: 'EUR',
            isDeductible: false,
            taxBreakdown: const <TaxBreakdownLine>[],
            items: const <ReceiptLineItem>[
              ReceiptLineItem(
                id: 'itm-edit-1',
                lineIndex: 1,
                rawName: 'Café con leche',
                normalizedName: 'café con leche',
                quantity: 1,
                unitPriceCents: 450,
                weightKg: 0,
                pricePerKgCents: 0,
                totalPriceCents: 450,
              ),
            ],
          ),
        );

        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        await tester.pumpWidget(KestaApp(cubit: cubit, initialLocation: '/'));
        await tester.pumpAndSettle();

        // Open S05 details
        await tester.tap(find.text('Café Sol'));
        await tester.pumpAndSettle();
        expect(find.text('Detalles del Ticket'), findsOneWidget);

        // Open S04 edit
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Editar Ticket'), findsOneWidget);

        // Change category using KestaDropdownField
        await tester.tap(find.byType(KestaDropdownField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restaurantes y Cafés').last);
        await tester.pumpAndSettle();

        // Save
        await tester.tap(find.byIcon(Icons.check_rounded));
        await tester.pumpAndSettle();

        // Should be back on S05 with updated category, NOT duplicated
        expect(find.text('Detalles del Ticket'), findsOneWidget);
        expect(find.text('Ticket no encontrado.'), findsNothing);
        expect(find.text('Restaurantes y Cafés'), findsOneWidget);

        // Press Back -> must return to Home, NOT Ticket no encontrado
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Ticket no encontrado.'), findsNothing);
        expect(find.text('Café Sol'), findsOneWidget);
      },
    );
  });

  group('Full EN Localization, Real Connectivity Trigger & Hybrid Onboarding', () {
    testWidgets(
      'English locale translates Home & Settings and removes Simulate Offline switch',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        await repo.updateLocale('en');
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        await tester.pumpWidget(KestaApp(cubit: cubit, initialLocation: '/'));
        await tester.pumpAndSettle();

        expect(find.text('Welcome back,'), findsOneWidget);
        expect(find.text('Total spent in receipts'), findsOneWidget);

        await tester.pumpWidget(
          KestaApp(
            key: const ValueKey<String>('settings-en'),
            cubit: cubit,
            initialLocation: '/settings',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Settings & Export'), findsOneWidget);
        expect(find.text('Preferences'), findsOneWidget);
        expect(find.textContaining('Simulate offline'), findsNothing);
        expect(find.textContaining('Simular modo'), findsNothing);
      },
    );

    testWidgets(
      'Connectivity stream going offline triggers custom SnackBar and orange AppBar chip',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final StreamController<bool> netController =
            StreamController<bool>.broadcast();
        addTearDown(netController.close);

        final _FakeConnectivityService fakeNet = _FakeConnectivityService(
          netController.stream,
        );
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(
          repo,
          connectivityService: fakeNet,
        );
        await cubit.initialize();

        await tester.pumpWidget(KestaApp(cubit: cubit, initialLocation: '/'));
        await tester.pumpAndSettle();

        expect(find.text('Modo Offline'), findsNothing);

        // Simulate internet loss
        netController.add(false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Modo Offline'), findsOneWidget);
        expect(find.textContaining('Sin conexión a internet'), findsOneWidget);

        // Simulate internet restored
        netController.add(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Modo Offline'), findsNothing);
        expect(find.textContaining('Conexión restaurada'), findsOneWidget);
      },
    );

    test(
      'Hybrid onboarding detection shows tutorial only on fresh install with empty account',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final LocalMemoryTicketRepository emptyRepo =
            LocalMemoryTicketRepository(useSeedData: false);
        final TicketsCubit freshCubit = TicketsCubit(emptyRepo);
        await freshCubit.initialize();

        expect(await freshCubit.shouldShowOnboarding(), isTrue);

        await freshCubit.markOnboardingCompleted();
        expect(await freshCubit.shouldShowOnboarding(), isFalse);

        // Reset local flag but simulate veteran user who already has receipts
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final LocalMemoryTicketRepository veteranRepo =
            LocalMemoryTicketRepository(useSeedData: true);
        final TicketsCubit veteranCubit = TicketsCubit(veteranRepo);
        await veteranCubit.initialize();

        expect(await veteranCubit.shouldShowOnboarding(), isFalse);
      },
    );

    test(
      'ReceiptEntity.formattedDateForLocale formats English dates properly',
      () {
        final ReceiptEntity r = ReceiptEntity(
          id: 'rcp-date-1',
          merchantName: 'DIA',
          categorySlug: 'supermarket',
          categoryName: 'Supermercado',
          purchaseDate: DateTime(2026, 11, 24),
          totalCents: 100,
          currency: 'EUR',
          taxBreakdown: const <TaxBreakdownLine>[],
          items: const <ReceiptLineItem>[],
        );

        expect(r.formattedDateForLocale('es'), '24 nov 2026');
        expect(r.formattedDateForLocale('en'), 'Nov 24, 2026');
      },
    );

    testWidgets(
      'Offline scan failure modal hides tips/camera/gallery and shows PrimaryGradientButton manual entry',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (BuildContext ctx) => ElevatedButton(
                  onPressed: () => showScanFailureBottomSheet(
                    context: ctx,
                    errorMessage: 'Sin conexión a internet.',
                    isOffline: true,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Necesitas conexión a internet para escanear'),
          findsOneWidget,
        );
        expect(find.text('Introducir manualmente'), findsOneWidget);
        expect(find.byType(PrimaryGradientButton), findsOneWidget);
        expect(find.text('CONSEJOS PARA UN ESCANEO PERFECTO'), findsNothing);
        expect(find.text('Reintentar con cámara'), findsNothing);
        expect(find.text('Elegir otra foto'), findsNothing);
      },
    );

    test(
      'Centralized error mapper & localizer translate network/auth/timeout errors cleanly in ES & EN',
      () {
        final Failure socketFail = mapExceptionToFailure(
          const SocketException('Failed host lookup: example.supabase.co'),
          isAuth: true,
        );
        expect(socketFail, isA<NetworkFailure>());
        expect(socketFail.code, AppErrorCode.authOffline);

        final Failure timeoutFail = mapExceptionToFailure(
          TimeoutException('Request timed out'),
        );
        expect(timeoutFail.code, AppErrorCode.serverTimeout);

        final AppLocalizationsEs es = AppLocalizationsEs();
        final AppLocalizationsEn en = AppLocalizationsEn();

        expect(
          localizedFailureMessage(socketFail, es),
          contains('no hay conexión a internet'),
        );
        expect(
          localizedFailureMessage(socketFail, en),
          contains('no internet connection'),
        );
        expect(
          localizedFailureMessage(socketFail, en),
          isNot(contains('SocketException')),
        );
        expect(
          localizedFailureMessage(timeoutFail, en),
          en.errServerTimeout,
        );

        expect(
          detectDeviceLocaleCode(
            localeOverride: const Locale('en', 'US'),
            fallbackToEsInTests: false,
          ),
          'en',
        );
        expect(
          detectDeviceLocaleCode(
            localeOverride: const Locale('es', 'ES'),
            fallbackToEsInTests: false,
          ),
          'es',
        );
        expect(
          detectDeviceLocaleCode(
            localeOverride: const Locale('fr', 'FR'),
            fallbackToEsInTests: false,
          ),
          'en',
        );
      },
    );

    testWidgets(
      'Auth screen shows persistent offline auth banner instead of tickets SnackBar and clears it when online',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final StreamController<bool> netController =
            StreamController<bool>.broadcast();
        addTearDown(netController.close);

        final _FakeConnectivityService fakeNet = _FakeConnectivityService(
          netController.stream,
        );
        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(
          repo,
          connectivityService: fakeNet,
        );
        await cubit.initialize();

        await tester.pumpWidget(KestaApp(cubit: cubit, initialLocation: '/auth'));
        await tester.pumpAndSettle();

        netController.add(false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.textContaining('No se puede iniciar sesión ni crear una cuenta'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Tus tickets guardados siguen disponibles'),
          findsNothing,
        );

        netController.add(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.textContaining('No se puede iniciar sesión ni crear una cuenta'),
          findsNothing,
        );
        expect(find.textContaining('Conexión restaurada'), findsNothing);
      },
    );

    testWidgets(
      'Deep link /auth-callback#access_token authenticates user and opens app automatically',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();
        expect(cubit.state.isAuthenticated, isFalse);

        await tester.pumpWidget(
          KestaApp(
            cubit: cubit,
            initialLocation:
                '/auth-callback#access_token=test-jwt-123&refresh_token=test-rt-456&type=signup',
          ),
        );
        await tester.pumpAndSettle();

        expect(cubit.state.isAuthenticated, isTrue);
      },
    );

    testWidgets(
      'Recovery deep link /auth-callback#access_token&type=recovery opens ResetPasswordScreen and saves directly to Home',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
          useSeedData: false,
        );
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        await tester.pumpWidget(
          KestaApp(
            cubit: cubit,
            initialLocation:
                '/auth-callback#access_token=rec-jwt-123&type=recovery',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nueva contraseña'), findsOneWidget);

        await tester.enterText(
          _fieldByLabel('Nueva contraseña (mín. 6 caracteres)'),
          'nuevaPass123',
        );
        await tester.enterText(
          _fieldByLabel('Confirmar nueva contraseña'),
          'nuevaPass123',
        );
        await tester.tap(find.text('Guardar y entrar'));
        await tester.pumpAndSettle();

        expect(cubit.state.isAuthenticated, isTrue);
      },
    );

    testWidgets(
      'App reserves bottom system navigation bar inset (e.g. Xiaomi 3-button bar) above FloatingBottomDock',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1080, 2400));
        tester.view.padding = const FakeViewPadding(bottom: 144);
        addTearDown(() {
          tester.view.resetPadding();
          tester.binding.setSurfaceSize(null);
        });

        final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
        final TicketsCubit cubit = TicketsCubit(repo);
        await cubit.initialize();

        await tester.pumpWidget(KestaApp(cubit: cubit, initialLocation: '/'));
        await tester.pumpAndSettle();

        final Rect dockRect = tester.getRect(find.byType(FloatingBottomDock));
        final double navBarHeight =
            tester.view.padding.bottom / tester.view.devicePixelRatio;

        // Dock bottom (2332) must stay strictly above the 48dp system navigation bar (2400 - 48 = 2352).
        expect(dockRect.bottom, lessThanOrEqualTo(2400.0 - navBarHeight));
      },
    );
  });
}

final class _FakeConnectivityService implements ConnectivityService {
  _FakeConnectivityService(this._stream);

  final Stream<bool> _stream;

  @override
  Stream<bool> get onOnlineStatusChanged => _stream;

  @override
  Future<bool> isOnline() async => true;
}
