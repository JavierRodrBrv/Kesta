# Build Log — SmartTickets (`output/SmartTickets/`)

| ID | Screen | Date | Status | Notes / What was harder than expected |
| --- | --- | --- | --- | --- |
| `S01` | Iniciar Sesión / Registro (`s01_auth_screen.dart`) | 2026-11-02 | **done** | OAuth buttons (Google/Apple), email/password inputs with visibility toggle, register/login mode switch, validation error state. |
| `S02` | Inicio / Mis Tickets (`s02_home_screen.dart`) | 2026-11-02 | **done** | Built with `CustomScrollView` + `SliverList.separated`, user avatar initials, offline cache badge, empty state (`_EmptyReceiptsView`), and `FloatingBottomDock`. |
| `S03` | Escáner IA de Documento (`s03_scanner_screen.dart`) | 2026-11-02 | **done** | Top control bar (`Cancelar`, `Flash`, `Filtro Color/B&N`, `Automático/Manual`), perspective blue quad over receipt with IVA breakdown, gallery import, and offline error guard. |
| `S04` | Revisar / Editar Ticket (`s04_review_ticket_screen.dart`) | 2026-11-02 | **done** | Line-by-line editor (`#1`, `#2`...) with `Cantidad`, `Precio unitario`, `Peso (kg)`, `Precio por kg`, automatic total recalculation, `+ Añadir` pill button, and item deletion. |
| `S05` | Detalles del Ticket (`s05_ticket_details_screen.dart`) | 2026-11-02 | **done** | Itemized list of `ProductLineCard` rows (`3,89 €`, `2,18 €`...), edit ticket trigger, delete confirmation dialog, and tap-to-open `S08` Price History. |
| `S06` | Buscador y Filtros de Tickets (`s06_search_screen.dart`) | 2026-11-02 | **done** | Instant full-text search across merchant names and product lines (`tedi` -> `33,55 €`), clear button, and bottom-sheet category filter. |
| `S07` | Estadísticas y Análisis (`s07_analytics_screen.dart`) | 2026-11-02 | **done** | `SegmentedPeriodSelector` (`Este mes`, `Este año`, `Todo`), `KpiSummaryCard` (`6 Tickets`, `316,35 €`, `52,72 €`), `Tiendas` (`supermercado s.a.`, `mercado s.a.`), `Gastos por mes` and category progress bars. |
| `S08` | Comparador e Historial de Precios (`s08_price_history_screen.dart`) | 2026-11-02 | **done** | Cross-store comparison (`supermercado s.a.` vs `mercado s.a.`), lowest/last/highest metrics, `Mejor precio` badge, and price-drop alert toggle. |
| `S09` | Presupuestos y Alertas (`s09_budgets_screen.dart`) | 2026-11-02 | **done** | Global and per-category monthly limits, progress bars with semantic states (`<80%` green, `>=80%` amber warning, `>=100%` red danger), and modal limit editor. |
| `S10` | Perfil, Ajustes y Exportación CSV (`s10_settings_screen.dart`) | 2026-11-02 | **done** | User profile card, `ES`/`EN` language switcher, offline mode simulator, UTF-8 BOM CSV export with deductible filter & VAT breakdown, and GDPR account deletion dialog. |
