# Plan de Tareas Técnicas — Presupuesto "Otros" y Gastos Recurrentes

## Fase 1 — Capa Domain (`CORE_AGENT`)
- [x] Añadir campos `isRecurring`, `recurringSeriesId`, `recurringDay`, `isRecurringActive` a `ReceiptEntity` y helper `canonicalCategorySlug` en `lib/features/tickets/domain/entities/ticket_entities.dart`.
- [x] Añadir entidad inmutable `RecurringExpenseEntity` en `lib/features/tickets/domain/entities/ticket_entities.dart`.
- [x] Crear `lib/features/tickets/domain/usecases/materialize_recurring_receipts_usecase.dart` (Dart puro, `call()` <= 10 líneas).
- [x] Crear `lib/features/tickets/domain/usecases/build_recurring_series_usecase.dart` (Dart puro, `call()` <= 10 líneas).
- [x] Actualizar contrato `lib/features/tickets/domain/repositories/ticket_repository.dart`.

## Fase 2 — Capa Data y Migración SQL (`DATA_AGENT`)
- [x] Crear `supabase/migrations/00002_recurring_expenses.sql` y aplicarla en Supabase (`jhvdnlqqpxtlopzuelsb`).
- [x] Actualizar `lib/features/tickets/data/repositories/local_memory_ticket_repository.dart`:
  - Añadir presupuesto `other` (`10000` céntimos por defecto) y usar `canonicalCategorySlug`.
  - Implementar `materializeRecurringReceipts`, `setRecurringSeriesActive` y `upsertRecurringExpense`.
  - Conservar campos de recurrencia en `replaceReceiptId` (`KI-007`).
- [x] Actualizar `lib/features/tickets/data/repositories/supabase_rest_ticket_repository.dart`:
  - Enviar campos de recurrencia a `save_verified_receipt` con fingerprint determinista para ocurrencias recurrentes.
  - Implementar `materializeRecurringReceipts`, `setRecurringSeriesActive` (con `PATCH` REST) y `upsertRecurringExpense`.

## Fase 3 — Capa Presentation, Routing e i18n (`PRESENTATION_AGENT`)
- [x] Añadir todas las claves ES y EN en `lib/l10n/app_es.arb` y `lib/l10n/app_en.arb` y ejecutar `flutter gen-l10n`.
- [x] Actualizar `lib/features/tickets/presentation/bloc/tickets_cubit.dart` (`recurringSeries` en estado, materialización en `initialize`/`syncWithCloud`, acciones `updateDraftRecurring`, `saveRecurringExpense`, `toggleRecurringSeriesActive`).
- [x] Crear `lib/features/tickets/presentation/screens/s12_recurring_expenses_screen.dart` (Slivers, resumen total fijo, listado, modal alta/edición rápida).
- [x] Registrar ruta `/recurring` en `lib/app/router/app_router.dart`.
- [x] Actualizar `kesta_primitives.dart` (`ReceiptSummaryCard`), `s02_home_screen.dart`, `s04_review_ticket_screen.dart`, `s05_ticket_details_screen.dart` y `s07_analytics_screen.dart`.

## Fase 4 — CI/CD Quality Gates (`DEVOPS_AGENT`)
- [x] Añadir `dart analyze` y `flutter test` antes de build en `.github/workflows/deploy_web.yml` y `.github/workflows/release_android.yml`.

## Fase 5 — QA, Testing y Auditoría (`QA_AGENT`)
- [x] Crear `test/budgets_other_and_recurring_test.dart` cubriendo AC-01 a AC-06.
- [x] Ejecutar `dart analyze` (0 warnings / 0 errores) y `flutter test` (100 % verde — 56/56).
- [x] Gatekeeper final (`READY FOR USER TESTING` — sin bump de versión ni push/tag hasta validación del usuario).
