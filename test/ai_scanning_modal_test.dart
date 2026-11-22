import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesta_app/features/tickets/presentation/widgets/ai_scanning_modal.dart';

void main() {
  group('AiScanningModal Tests', () {
    testWidgets('Stays visible while task runs and closes on completion',
        (WidgetTester tester) async {
      final Completer<bool> taskCompleter = Completer<bool>();
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return ElevatedButton(
                  onPressed: () async {
                    result = await showAiScanningModal(
                      context: context,
                      scanTask: () => taskCompleter.future,
                      title: 'Leyendo ticket con IA',
                      subtitle: 'Analizando imagen y detectando texto...',
                    );
                  },
                  child: const Text('Launch Modal'),
                );
              },
            ),
          ),
        ),
      );

      // Modal is not visible initially
      expect(find.text('Leyendo ticket con IA'), findsNothing);

      // Tap launch button
      await tester.tap(find.text('Launch Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Modal is now visible and shows title and first step
      expect(find.text('Leyendo ticket con IA'), findsOneWidget);
      expect(
        find.text('Analizando imagen y detectando texto...'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Fast-forward 3 seconds (previously the SnackBar would have vanished, but the modal stays!)
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Leyendo ticket con IA'), findsOneWidget);
      expect(
        find.text('Leyendo con Gemini Flash (detección de productos y precios)...'),
        findsOneWidget,
      );

      // Fast-forward another 3 seconds (total 6s)
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Leyendo ticket con IA'), findsOneWidget);
      expect(
        find.text('Afinando precisión con modelo multimodal de respaldo...'),
        findsOneWidget,
      );

      // Complete the task
      taskCompleter.complete(true);
      await tester.pumpAndSettle();

      // Modal automatically dismissed on task completion
      expect(find.text('Leyendo ticket con IA'), findsNothing);
      expect(result, isTrue);
    });

    testWidgets('Can be cancelled by user tapping Cancelar',
        (WidgetTester tester) async {
      final Completer<bool> taskCompleter = Completer<bool>();
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return ElevatedButton(
                  onPressed: () async {
                    result = await showAiScanningModal(
                      context: context,
                      scanTask: () => taskCompleter.future,
                    );
                  },
                  child: const Text('Launch Modal'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Launch Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Cancelar'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Leyendo ticket con IA...'), findsNothing);
      expect(result, isFalse);
    });
  });
}
