import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kesta_app/core/theme/app_colors.dart';
import 'package:kesta_app/features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'package:kesta_app/features/tickets/domain/entities/ticket_entities.dart';
import 'package:kesta_app/features/tickets/presentation/bloc/tickets_cubit.dart';
import 'package:kesta_app/features/tickets/presentation/screens/s10_settings_screen.dart';
import 'package:kesta_app/features/tickets/presentation/widgets/add_ticket_bottom_sheet.dart';
import 'package:kesta_app/main.dart';

void main() {
  group('Add Ticket Modal — PRO Badge Removal', () {
    testWidgets('AddTicketModal has NO Pro badges and all options are accessible', (WidgetTester tester) async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: Scaffold(
              body: Builder(
                builder: (BuildContext context) => ElevatedButton(
                  onPressed: () => showAddTicketModal(context),
                  child: const Text('Abrir Modal'),
                ),
              ),
            ),
          ),
        ),
      );

      // Open modal
      await tester.tap(find.text('Abrir Modal'));
      await tester.pumpAndSettle();

      // Assert modal elements
      expect(find.text('Añadir Ticket'), findsOneWidget);
      expect(find.text('Escanear con cámara'), findsOneWidget);
      expect(find.text('Importar PDF o imagen'), findsOneWidget);
      expect(find.text('Elegir de la galería'), findsOneWidget);
      expect(find.text('Entrada manual'), findsOneWidget);

      // Assert that 'PRO' text badge is NOT present anywhere in the modal
      expect(find.text('PRO'), findsNothing);
    });
  });

  group('S10 Settings Screen — Freemium & New Help/Legal Options', () {
    testWidgets('renders Freemium badge, Theme selector, Tutorial, Privacidad, EULA and Contacto', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1080, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Freemium badge
      expect(find.text('Freemium'), findsOneWidget);
      expect(find.text('Ilimitado'), findsNothing);

      // Theme options
      expect(find.text('Tema'), findsOneWidget);
      expect(find.text('Oscuro'), findsOneWidget);
      expect(find.text('Claro'), findsOneWidget);
      expect(find.text('Auto'), findsOneWidget);

      // Help & Legal options
      expect(find.text('Ayuda y Legal'), findsOneWidget);
      expect(find.text('Ver el tutorial'), findsOneWidget);
      expect(find.text('Privacidad'), findsOneWidget);
      expect(find.text('EULA'), findsOneWidget);
      expect(find.text('Contáctanos'), findsOneWidget);
      expect(find.text('Valorar la app'), findsOneWidget);
    });

    testWidgets('opens full-screen Onboarding tutorial from Settings with animated slides', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1080, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        KestaApp(cubit: cubit, initialLocation: '/settings'),
      );
      await tester.pumpAndSettle();

      // Tap 'Ver el tutorial'
      await tester.tap(find.text('Ver el tutorial'));
      await tester.pumpAndSettle();

      // Assert slide 1 is displayed
      expect(find.text('PASO 1 DE 4'), findsOneWidget);
      expect(find.text('Escanea tu ticket en 1 toque'), findsOneWidget);
      expect(find.text('Siguiente'), findsOneWidget);

      // Tap 'Siguiente' to slide 2
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('PASO 2 DE 4'), findsOneWidget);
      expect(find.text('Filtra tus gastos al instante'), findsOneWidget);

      // Close tutorial (pops back to Settings)
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.text('PASO 2 DE 4'), findsNothing);
      expect(find.text('Ajustes y Exportación'), findsOneWidget);
    });

    testWidgets('opens Privacy modal with RGPD legal sections', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1080, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'Privacidad'
      await tester.tap(find.text('Privacidad'));
      await tester.pumpAndSettle();

      // Assert Privacy policy modal
      expect(find.text('Privacidad'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Responsable del Tratamiento'), findsOneWidget);
    });

    testWidgets('opens EULA modal with license terms', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1080, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'EULA'
      await tester.tap(find.text('EULA'));
      await tester.pumpAndSettle();

      // Assert EULA modal
      expect(find.text('EULA'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Concesión de Licencia'), findsOneWidget);
    });

    testWidgets('opens Contact modal with single Abrir app de correo button and no exposed email', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1080, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'Contáctanos'
      await tester.tap(find.text('Contáctanos'));
      await tester.pumpAndSettle();

      // Assert clean single mail button without exposing email address
      expect(find.text('Contáctanos'), findsAtLeastNWidgets(1));
      expect(find.text('Abrir app de correo'), findsOneWidget);
      expect(find.byIcon(Icons.email_rounded), findsOneWidget);
      expect(find.textContaining('andaluzcode@gmail.com'), findsNothing);
    });

    testWidgets('navigates Tutorial from Settings to step 4 and pops back on Entendido', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1080, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        KestaApp(cubit: cubit, initialLocation: '/settings'),
      );
      await tester.pumpAndSettle();

      // Tap 'Ver el tutorial'
      await tester.tap(find.text('Ver el tutorial'));
      await tester.pumpAndSettle();

      // Advance through slides: 1 -> 2 -> 3 -> 4
      for (int i = 0; i < 3; i++) {
        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
      }

      // Assert slide 4 is reached with Entendido button (pops back to Settings, never scanner)
      expect(find.text('TU PRIMER PASO'), findsOneWidget);
      expect(find.text('Entendido'), findsOneWidget);

      // Tap 'Entendido' -> pops back to Settings
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      expect(find.text('TU PRIMER PASO'), findsNothing);
      expect(find.text('Ajustes y Exportación'), findsOneWidget);
    });

    test('Global Light Mode vs Dark Mode colors are centralized and dynamic', () {
      // In dark mode:
      AppColors.isLightMode = false;
      expect(AppColors.bg, const Color(0xFF0F1210));
      expect(AppColors.surface, const Color(0xFF181D1A));
      expect(AppColors.text, const Color(0xFFF2F6F4));
      expect(AppColors.accentText, const Color(0xFF38E29D));

      // In light mode:
      AppColors.isLightMode = true;
      expect(AppColors.bg, const Color(0xFFF8FAFC));
      expect(AppColors.surface, const Color(0xFFFFFFFF));
      expect(AppColors.text, const Color(0xFF0F172A));
      expect(AppColors.accentText, const Color(0xFF0B8457));

      // Reset
      AppColors.isLightMode = false;
    });
  });

  group('Offline Mode Functionality — Detailed Testing', () {
    test('Offline mode blocks AI scanning and allows local receipt saving', () async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(useSeedData: false);
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      // 1. Initial online state
      expect(cubit.state.isOfflineSimulated, isFalse);

      // 2. Toggle offline mode
      cubit.toggleOfflineMode(true);
      expect(cubit.state.isOfflineSimulated, isTrue);
      expect(repo.isOfflineSimulated, isTrue);

      // 3. AI scan while offline is blocked with NetworkFailure
      final bool scanResult = await cubit.scanReceiptWithAi();
      expect(scanResult, isFalse);
      expect(cubit.state.status, TicketsStatus.failure);
      expect(cubit.state.errorMessage, contains('Necesitas conexión a internet'));

      // 4. Creating manual receipt offline succeeds and persists in local storage
      cubit.startManualReceiptDraft();
      expect(cubit.state.activeDraft, isNotNull);

      cubit.updateDraftMerchant('Supermercado Offline');
      cubit.addDraftLineItem();
      expect(cubit.state.activeDraft!.items.isNotEmpty, isTrue);

      final bool saved = await cubit.saveDraftReceipt();
      expect(saved, isTrue);
      expect(cubit.state.receipts.length, 1);
      expect(cubit.state.receipts.first.merchantName, 'Supermercado Offline');

      // 5. Analytics work locally offline
      await cubit.changeAnalyticsPeriod(AnalyticsPeriod.month);
      expect(cubit.state.analyticsSummary, isNotNull);

      // 6. Toggle back online
      cubit.toggleOfflineMode(false);
      expect(cubit.state.isOfflineSimulated, isFalse);
      expect(repo.isOfflineSimulated, isFalse);
    });

    test('Local signOut followed by signIn preserves saved receipts on disk', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository(
        useSeedData: false,
      );
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await cubit.signIn(email: 'tester@kesta.app', provider: 'email');
      cubit.startManualReceiptDraft();
      cubit.updateDraftMerchant('Mercado Central');
      cubit.addDraftLineItem();
      final bool saved = await cubit.saveDraftReceipt();
      expect(saved, isTrue);
      expect(cubit.state.receipts.length, 1);

      await cubit.signOut();
      expect(cubit.state.receipts, isEmpty);

      await cubit.signIn(email: 'tester@kesta.app', provider: 'email');
      expect(cubit.state.receipts.length, 1);
      expect(cubit.state.receipts.first.merchantName, 'Mercado Central');
    });
  });
}
