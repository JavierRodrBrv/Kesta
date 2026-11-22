import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesta_app/core/theme/app_theme.dart';
import 'package:kesta_app/features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'package:kesta_app/features/tickets/domain/entities/ticket_entities.dart';
import 'package:kesta_app/features/tickets/presentation/bloc/tickets_cubit.dart';
import 'package:kesta_app/features/tickets/presentation/screens/s01_auth_screen.dart';
import 'package:kesta_app/features/tickets/presentation/screens/s05_ticket_details_screen.dart';
import 'package:kesta_app/features/tickets/presentation/screens/s10_settings_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() {
  group('ReceiptEntity Image Paths', () {
    test('serializes and deserializes imageLocalPath and imageStoragePath', () {
      final ReceiptEntity receipt = ReceiptEntity(
        id: 'rcp-test-01',
        merchantName: 'Mercadona S.A.',
        categorySlug: 'supermarket',
        categoryName: 'Supermercado',
        purchaseDate: DateTime(2026, 3, 20),
        totalCents: 1540,
        currency: 'EUR',
        imageLocalPath: '/data/user/0/com.kestaapp.kesta_app/receipt_123.jpg',
        imageStoragePath: 'usr-1/receipt_123.jpg',
        items: const <ReceiptLineItem>[],
        taxBreakdown: const <TaxBreakdownLine>[],
      );

      final Map<String, dynamic> json = receipt.toJson();
      expect(json['image_local_path'], '/data/user/0/com.kestaapp.kesta_app/receipt_123.jpg');
      expect(json['image_storage_path'], 'usr-1/receipt_123.jpg');

      final ReceiptEntity fromJson = ReceiptEntity.fromJson(json);
      expect(fromJson.imageLocalPath, receipt.imageLocalPath);
      expect(fromJson.imageStoragePath, receipt.imageStoragePath);
      expect(fromJson, equals(receipt));
    });
  });

  group('S05 — TicketDetailsScreen Zoomable Photo', () {
    testWidgets('renders photo preview and opens InteractiveViewer on tap', (WidgetTester tester) async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      final ReceiptEntity testReceiptWithPhoto = ReceiptEntity(
        id: 'rcp-photo-test',
        merchantName: 'Alcampo S.A.',
        categorySlug: 'supermarket',
        categoryName: 'Supermercado',
        purchaseDate: DateTime(2026, 3, 21),
        totalCents: 4250,
        currency: 'EUR',
        imageStoragePath: 'test_receipt_storage.jpg',
        items: const <ReceiptLineItem>[
          ReceiptLineItem(
            id: 'itm-1',
            lineIndex: 1,
            rawName: 'Café Grano 500g',
            normalizedName: 'café grano 500g',
            quantity: 1,
            unitPriceCents: 4250,
            weightKg: 0.5,
            pricePerKgCents: 8500,
            totalPriceCents: 4250,
          ),
        ],
        taxBreakdown: const <TaxBreakdownLine>[],
      );

      await repo.saveVerifiedReceipt(testReceiptWithPhoto);
      await cubit.initialize();
      cubit.selectReceipt(testReceiptWithPhoto.id);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: const TicketDetailsScreen(receiptId: 'rcp-photo-test'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify receipt photo container exists
      expect(find.text('Ticket físico escaneado'), findsOneWidget);
      expect(find.text('Toca para ampliar'), findsOneWidget);

      // Tap on photo to trigger InteractiveViewer dialog
      await tester.tap(find.text('Toca para ampliar'));
      await tester.pumpAndSettle();

      // Verify fullscreen zoomable dialog with InteractiveViewer is presented
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('Pellizca para hacer zoom en el ticket'), findsOneWidget);

      // Close dialog
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    });
  });

  group('S10 — SettingsScreen Consumer UI', () {
    testWidgets('has no developer API Key textfield and shows consumer quota', (WidgetTester tester) async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert developer input is completely gone
      expect(find.text('GEMINI_API_KEY'), findsNothing);
      expect(find.text('Motor IA (Gemini 2.5 Flash)'), findsNothing);

      // Assert consumer status card is present with freemium badge
      expect(find.text('Escáner Inteligente con IA'), findsOneWidget);
      expect(find.text('Freemium'), findsOneWidget);
      expect(find.text('Extracción con visión por computadora e IA generativa'), findsOneWidget);
    });
  });

  group('S01 — AuthScreen Platform Conditionals', () {
    testWidgets('renders Google sign-in and omits Apple sign-in on non-iOS platform', (WidgetTester tester) async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: BlocProvider<TicketsCubit>.value(
            value: cubit,
            child: const AuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Continuar con Google'), findsOneWidget);
      // In flutter test runner on Windows, Apple button must be omitted
      expect(find.text('Continuar con Apple'), findsNothing);
      expect(find.text('Correo electrónico'), findsOneWidget);
    });
  });
}
