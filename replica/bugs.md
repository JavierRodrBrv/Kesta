# Bug Reports — SmartTickets (`output/SmartTickets/`)

All bugs discovered and reproduced during automated E2E rendering and flow testing.
**Current status:** `0 open S1`, `0 open S2`, `0 open S3`, `0 open S4` (all 3 reproduced issues fixed and verified).

---

### BUG-001: Horizontal `RenderFlex` overflow on `KpiSummaryCard` and Store Insights at 390px–400px mobile width

- Severity: **S3**
- Flow / case: `F04 / F04-E1`
- Screen: `S07` (`s07_analytics_screen.dart` & `smart_tickets_primitives.dart`)
- Build: `initial-build`  Browser / device: `Flutter Test Viewport 400x800 & 390x844`

Steps
1. Open `/analytics` (`S07`) on a `390px` or `400px` wide mobile viewport.
2. Observe the 3-column `KpiSummaryCard` (`Tickets`, `Total gastado`, `Promedio`) and the `Tienda más visitada` / `Tienda más cara` rows.

Expected: All 3 KPI columns and store insight rows fit inside the `320px` inner card width without overflowing.
Actual: `RenderFlex overflowed by 39 pixels on the right` in `KpiSummaryCard` and `86 pixels` in `s07_analytics_screen.dart`.
Evidence: `test/widget_test.dart` initial run log (`RenderFlex#e441b OVERFLOWING`).
Suspected cause: `_KpiColumn` children were not wrapped in `Expanded` + `FittedBox(fit: BoxFit.scaleDown)`, and store name columns lacked `Expanded` with `TextOverflow.ellipsis`.
Status: **fixed** in `lib/core/widgets/smart_tickets_primitives.dart` and `lib/features/tickets/presentation/screens/s07_analytics_screen.dart` (verified by `flutter test`).

---

### BUG-002: Horizontal `RenderFlex` overflow on `S03` top camera control bar and receipt preview lines

- Severity: **S3**
- Flow / case: `F01 / F01-H1`
- Screen: `S03` (`s03_scanner_screen.dart`)
- Build: `initial-build`  Browser / device: `Flutter Test Viewport 400x800`

Steps
1. Navigate to `/scanner` (`S03`) on a `400px` wide screen.
2. Inspect the top camera bar (`Cancelar`, `Flash`, `Filtro`, `Automático`) and `_ReceiptPreviewLine` rows inside the `280px` blue perspective frame.

Expected: Buttons and receipt lines truncate or scale cleanly within the available width.
Actual: `RenderFlex overflowed by 30 pixels on the right` in the top bar and `39 pixels` in `_ReceiptPreviewLine`.
Evidence: `test/widget_test.dart` initial run log (`s03_scanner_screen.dart:59:26` and `272:14`).
Suspected cause: `TextButton` labels in the top bar and product names in `_ReceiptPreviewLine` were unconstrained inside `Row`.
Status: **fixed** in `lib/features/tickets/presentation/screens/s03_scanner_screen.dart` by wrapping text nodes in `Flexible`/`Expanded` with `TextOverflow.ellipsis`.

---

### BUG-003: Horizontal `RenderFlex` overflow on `S08` price metrics row and `S09` budget header row

- Severity: **S3**
- Flow / case: `F02 / F02-H1` and `F04 / F04-H1`
- Screen: `S08` (`s08_price_history_screen.dart`) and `S09` (`s09_budgets_screen.dart`)
- Build: `initial-build`  Browser / device: `Flutter Test Viewport 400x800`

Steps
1. Open `/products/ac.%20oliva%20suave%201l/history` (`S08`) and `/budgets` (`S09`).
2. Observe the 3-column price summary row in `S08` and the category title + edit button row in `S09`.

Expected: Columns and headers fit on narrow mobile screens without clipping.
Actual: `RenderFlex overflowed` on long Spanish labels (`Mínimo histórico`, `Presupuesto Mensual Global`).
Evidence: `test/widget_test.dart` initial run log (`s08_price_history_screen.dart:56` and `s09_budgets_screen.dart:102`).
Suspected cause: Missing `Expanded` wrappers around multi-column metric headers and budget category titles.
Status: **fixed** in `s08_price_history_screen.dart` and `s09_budgets_screen.dart` (verified by `flutter test`).
