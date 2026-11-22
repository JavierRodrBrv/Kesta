import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesta_app/features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'package:kesta_app/features/tickets/presentation/bloc/tickets_cubit.dart';
import 'package:kesta_app/main.dart';

Future<void> _captureScreen(
  WidgetTester tester, {
  required String route,
  required String filename,
  required TicketsCubit cubit,
  Size viewport = const Size(400, 800),
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;

  final GlobalKey boundaryKey = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: KestaApp(cubit: cubit, initialLocation: route),
    ),
  );
  await tester.pumpAndSettle();

  final RenderRepaintBoundary boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image image = await boundary.toImage(pixelRatio: 1.0);
  final ByteData? byteData = await image.toByteData(
    format: ui.ImageByteFormat.png,
  );
  if (byteData != null) {
    final Directory outDir = Directory('replica/clone-screens');
    if (!outDir.existsSync()) {
      outDir.createSync(recursive: true);
    }
    final File file = File('replica/clone-screens/$filename');
    await file.writeAsBytes(byteData.buffer.asUint8List());
  }
}

void main() {
  testWidgets(
    'Vertical slice E2E + all 10 screens render & capture clone-screens',
    (WidgetTester tester) async {
      final LocalMemoryTicketRepository repo = LocalMemoryTicketRepository();
      final TicketsCubit cubit = TicketsCubit(repo);
      await cubit.initialize();

      // Verify initial seed state
      expect(cubit.state.receipts.length, 6);
      expect(cubit.state.analyticsSummary?.totalSpentCents, 31635);

      // Prepare draft & price history so S04 and S08 have rich data when captured
      await cubit.scanReceiptWithAi();
      await cubit.loadProductPriceHistory('ac. oliva suave 1l');
      await cubit.searchReceipts('tedi');

      await tester.runAsync(() async {
        await _captureScreen(
          tester,
          route: '/auth',
          filename: 'S01-auth.png',
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/',
          filename: 'S02-home.png',
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/scanner',
          filename: 'S03-ai-scanner.png',
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/tickets/review',
          filename: 'S04-review-ticket.png',
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/tickets/rcp-super-01',
          filename: 'S01-price-history.png', // Matches reference S01-price-history.png (Detalles del Ticket)
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/tickets/search',
          filename: 'S06-search.png',
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/analytics',
          filename: 'S02-expense-analytics.png', // Matches reference S02-expense-analytics.png
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/products/ac.%20oliva%20suave%201l/history',
          filename: 'S08-price-comparator.png',
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/budgets',
          filename: 'S09-budgets.png',
          cubit: cubit,
        );
        await _captureScreen(
          tester,
          route: '/settings',
          filename: 'S10-settings.png',
          cubit: cubit,
        );
      });

      // Verify core loop mutation: add line item & save draft
      cubit.addDraftLineItem();
      expect(cubit.state.activeDraft?.items.length, 3);
      final bool saved = await cubit.saveDraftReceipt();
      expect(saved, isTrue);
      expect(cubit.state.receipts.length, 7);

      // Verify CSV export for autónomos
      final String? csv = await cubit.generateCsvExport(deductibleOnly: true);
      expect(csv, isNotNull);
      expect(csv, contains('tedi comercio s.l.u.'));
    },
  );
}
