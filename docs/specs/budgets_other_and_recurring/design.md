# Diseño Técnico — Presupuesto "Otros" y Gastos Recurrentes Mensuales

## 1. Arquitectura y Flujo de Datos

```mermaid
flowchart TD
    UI_S12["S12 RecurringExpensesScreen (/recurring)"] --> Cubit["TicketsCubit"]
    UI_S04["S04 ReviewTicketScreen (Switch Mensual)"] --> Cubit
    UI_S09["S09 BudgetsScreen (+ Otros)"] --> Cubit
    Cubit --> UC_Mat["MaterializeRecurringReceiptsUseCase (Domain)"]
    Cubit --> UC_Series["BuildRecurringSeriesUseCase (Domain)"]
    Cubit --> Repo["TicketRepository (Interface)"]
    Repo --> SupaRepo["SupabaseRestTicketRepository"]
    SupaRepo --> LocalRepo["LocalMemoryTicketRepository (SharedPreferences)"]
    SupaRepo --> SupaRPC["Supabase RPC save_verified_receipt + REST PATCH"]
```

## 2. Contratos de Dominio (`lib/features/tickets/domain/`)

### 2.1 `ReceiptEntity` (extensión retrocompatible en `ticket_entities.dart`)
- `bool isRecurring = false`
- `String? recurringSeriesId`
- `int? recurringDay` (`1..31`)
- `bool isRecurringActive = false`
- Helper puro `String canonicalCategorySlug(String? slug)` (sin dependencias de Flutter — `KI-001`).

### 2.2 `RecurringExpenseEntity` (inmutable, `Equatable`, en `ticket_entities.dart`)
- `String seriesId`
- `String merchantName`
- `String categorySlug`
- `String categoryName`
- `int amountCents`
- `String currency`
- `int dayOfMonth`
- `bool isDeductible`
- `bool isActive`
- `DateTime lastOccurrenceDate`
- `String latestReceiptId`
- `int occurrenceCount`

### 2.3 Casos de Uso Puros (`domain/usecases/`)
1. `MaterializeRecurringReceiptsUseCase` (`materialize_recurring_receipts_usecase.dart`):
   - Recibe `(List<ReceiptEntity> receipts, DateTime now)` y devuelve la lista de nuevos `ReceiptEntity` a persistir.
   - Usa funciones privadas atómicas (`<= 10 líneas`) para:
     - Agrupar por `recurringSeriesId` y obtener la plantilla más reciente activa.
     - Avanzar mes a mes hasta `(now.year, now.month)` evitando meses ya existentes.
     - Clamping seguro de día (`min(day, DateTime(year, month + 1, 0).day)`).
2. `BuildRecurringSeriesUseCase` (`build_recurring_series_usecase.dart`):
   - Agrupa `List<ReceiptEntity>` con `isRecurring == true` por `recurringSeriesId` y construye `List<RecurringExpenseEntity>` ordenadas (activas primero, luego por importe descendente).

### 2.4 Contrato `TicketRepository` (`ticket_repository.dart`)
Nuevos métodos:
- `Future<Either<Failure, List<ReceiptEntity>>> materializeRecurringReceipts({DateTime? now});`
- `Future<Either<Failure, void>> setRecurringSeriesActive({required String seriesId, required bool isActive});`
- `Future<Either<Failure, ReceiptEntity>> upsertRecurringExpense({String? seriesId, required String merchantName, required String categorySlug, required int amountCents, required int dayOfMonth, required bool isDeductible, DateTime? referenceNow});`

## 3. Persistencia Local y Supabase (`data/` + `supabase/migrations/`)

### 3.1 Presupuesto `other`
- `LocalMemoryTicketRepository._budgetLimitsCents`: incluir `'other': 10000` (100,00 €).
- `getBudgets()`: añadir 8.ª entrada `BudgetEntity(id: 'bdg-other', categorySlug: 'other', categoryLabel: 'Otros Gastos', ...)`.
- `spentForSlug`: comparar mediante `canonicalCategorySlug(r.categorySlug) == slug`.

### 3.2 Migración SQL `supabase/migrations/00002_recurring_expenses.sql`
- Añadir columnas a `public.receipts`:
  - `is_recurring boolean not null default false`
  - `recurring_series_id text`
  - `recurring_day smallint check (recurring_day is null or (recurring_day between 1 and 31))`
  - `is_recurring_active boolean not null default false`
- Índice parcial `idx_receipts_user_recurring` sobre `(user_id, recurring_series_id) where is_recurring = true`.
- Actualizar `public.save_verified_receipt` añadiendo 4 parámetros con `DEFAULT` al final para total retrocompatibilidad con `v1.0.0`.
- Fingerprint idempotente para instancias automáticas: `recurring_<seriesId>_<YYYY>_<MM>`.

## 4. Presentación (`presentation/` + `app/router/` + `l10n/`)
- **`TicketsCubit`**:
  - Llamar a `_repository.materializeRecurringReceipts()` durante `initialize()` y al final de `syncWithCloud()`.
  - Exponer `updateDraftRecurring(bool isRecurring)`, `saveRecurringExpense(...)` y `toggleRecurringSeriesActive(String seriesId, bool isActive)`.
  - Exponer getter/campo en `TicketsState`: `recurringSeries` calculado vía `BuildRecurringSeriesUseCase`.
- **`S12 — RecurringExpensesScreen` (`s12_recurring_expenses_screen.dart`)**:
  - Ruta `/recurring` en `app_router.dart`.
  - Cabecera resumen con total mensual fijo activo (`AppTextStyles.amountAccent`) y contador de gastos activos.
  - `CustomScrollView` + `SliverList.separated` con tarjetas por serie (icono categoría, nombre, día de cobro, importe tabular, switch activo/pausado, botón editar).
  - Diálogo/BottomSheet rápido para crear o editar gasto recurrente (sin líneas de producto, con normalización de coma decimal `KI-005`).
- **Integración UI existente:**
  - `S02` (`HomeScreen`): botón `Icons.repeat_rounded` junto a búsqueda + `isRecurring` en `ReceiptSummaryCard`.
  - `S07` (`AnalyticsScreen`): botón `Icons.repeat_rounded` a la izquierda del título (simétrico a Presupuestos).
  - `S04` (`ReviewTicketScreen`): `SwitchListTile` "Gasto recurrente mensual" debajo de deducible.
  - `S05` (`TicketDetailsScreen`): badge "Recurrente · Día X" + acceso rápido a `/recurring`.
  - `ReceiptSummaryCard` (`kesta_primitives.dart`): parámetro opcional `bool isRecurring = false` con chip discreto `↻`.
- **i18n:** Todas las nuevas cadenas en `app_es.arb` y `app_en.arb`, regeneradas con `flutter gen-l10n`.
