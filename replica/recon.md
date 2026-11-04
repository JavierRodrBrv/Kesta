# Recon map: Smart Tickets (Flutter Mobile — iOS & Android)

Scope: Core Loop completo — Escaneo de tickets con IA (cámara/galería), verificación y edición línea por línea, listado/búsqueda de tickets, analítica de gastos y presupuestos mensuales/por categoría, historial comparativo de precios por producto y comercio, y exportación contable (CSV/PDF).
For: Producto comercial SaaS / App B2C y para autónomos (en `output/SmartTickets/`)
Date: 2026-11-02

## Sources

| # | source | URL | notes |
| --- | --- | --- | --- |
| 1 | marketing site (ES) | https://www.smartticketsapp.com/es | Posicionamiento, propuesta de valor, casos de uso (familias, autónomos, ahorro, viajeros), 3 pasos del core loop y FAQ estructurado (JSON-LD). |
| 2 | marketing site (EN) | https://www.smartticketsapp.com/en | Versión en inglés; confirma soporte bilingüe completo (UI y OCR/IA en español e inglés). |
| 3 | app store listing (ES/US) | https://apps.apple.com/app/id6743416159 | `Smart Tickets: Escáner IA` (v1.21.0). 8 capturas oficiales de pantallas reales, descripción funcional y notas de versión. |
| 4 | google play listing | https://play.google.com/store/apps/details?id=com.lghdeveloper.ticketsapp | `Smart Tickets: Receipt Scanner` (por LGHDeveloper). Confirma paridad iOS/Android y modelo Freemium. |
| 5 | privacy policy | https://www.smartticketsapp.com/es/privacy | Revela la arquitectura de procesamiento efímero de IA (Google Cloud Vertex AI / Gemini como primario y OpenAI GPT-5 mini como fallback), Firebase Analytics y flujo de borrado de cuenta en 4 pasos. |
| 6 | terms & EULA | https://www.smartticketsapp.com/es/terms | Confirma modelo Freemium con funciones premium opcionales para alto volumen, requisitos de red para el escaneo en la nube y consulta offline del historial. |

> **Nota sobre Términos de Uso:** Los términos de Smart Tickets prohíben descompilar el binario o extraer su código fuente. Este reconocimiento se ha realizado **100% clean-room** exclusivamente a partir de páginas públicas, metadatos de tiendas oficiales y capturas públicas de referencia guardadas en `replica/screens/`.

## Core loop

El usuario apunta con la cámara a un ticket físico o sube uno digital, la IA en la nube extrae comercio, fecha, líneas de producto (cantidad, peso, precio unitario y total) en menos de 3 segundos, el usuario verifica/edita cualquier línea antes de guardar, y la app actualiza al instante sus estadísticas mensuales, alertas de presupuesto e historial comparativo de precios por producto.

## Screens

| ID | screen | route / how to reach | purpose | key components | states seen |
| --- | --- | --- | --- | --- | --- |
| S01 | Iniciar Sesión / Registro | `/auth` (arranque sin sesión) | Autenticar al usuario mediante OAuth (Google / Apple) o correo y contraseña para sincronizar sus tickets en la nube. | Botones OAuth (`Continuar con Google`, `Continuar con Apple`), separador `o`, `TextField` correo, `TextField` contraseña con toggle de visibilidad, botón primario con gradiente `Iniciar Sesión`, link `¿No tienes una cuenta? Regístrate`. | default, password hidden/visible, validation error, loading auth |
| S02 | Inicio / Mis Tickets (Home) | `/` (Tab 1 del Bottom Dock) | Mostrar el saludo personalizado, acceso al perfil, buscador global y el listado cronológico de tickets escaneados. | Header con `Avatar` circular (inicial del usuario) e icono `Search`, saludo (`Hola de nuevo, <Nombre>`), lista de `ReceiptSummaryCard` (comercio, fecha, total en azul), `EmptyStateView` (`No hay tickets`), `FloatingBottomDock` (Home, Escáner central, Estadísticas). | empty (`appstore_es_03.png`), filled (lista de tickets), offline cached, loading skeleton |
| S03 | Escáner IA de Documento | `/scanner` (Botón central del Bottom Dock) | Capturar la foto del ticket con detección automática de bordes, corrección de perspectiva y filtro de legibilidad. | Visor de cámara a pantalla completa, barra superior (`Cancelar`, toggle `Flash`, selector de filtro `Color`/B&N, toggle `Automático`/Manual), polígono azul de recorte sobre el ticket, hint `Coloca el documento en el visor`, botón disparador circular blanco. | auto-detecting polygon (`S03-ai-scanner.png`), flash on/off, filter pill (`Color`), permission denied, processing AI overlay |
| S04 | Revisar / Editar Ticket | `/tickets/review` (post-escaneo) o `/tickets/:id/edit` | Verificar los datos extraídos por la IA y corregir fecha, comercio o cualquier línea de producto antes de confirmar el guardado. | Top bar (`<-`, título `Editar Ticket`, botón check azul `✓`), tarjeta `Fecha` (`DatePickerField`), cabecera `Productos` con botón pill `+ Añadir`, lista numerada de `EditableLineItemCard` (`#1`, `#2` con icono papelera roja, `Nombre`, `Cantidad`, `Precio unitario`, `Peso (kg)`, `Precio por kg`, `Precio total`). | filled from AI (`appstore_es_05.png`), manual item added, validation error, saving loading |
| S05 | Detalles del Ticket | `/tickets/:id` (tap en un ticket en S02 o S06) | Consultar el desglose completo de productos de un ticket guardado, borrar el ticket o tocar un producto para comparar su precio histórico. | Top bar (`<-`, título `Detalles del Ticket`, icono papelera roja), subtítulo `Productos` + hint `Toca un producto para ver comparación de precios`, lista de `ProductLineCard` (nombre en blanco, `Cantidad: n` en gris, importe en azul a la derecha). | filled (`S01-price-history.png`), delete confirmation modal, loading |
| S06 | Buscador y Filtros de Tickets | `/tickets/search` (icono lupa en S02) | Buscar tickets por nombre de comercio, producto, categoría o rango de fechas. | Barra superior con botón `<-`, `SearchBarInput` con icono lupa y botón limpiar `×`, botón circular de filtros avanzados, lista de resultados `ReceiptSummaryCard` (`tedi comercio s.l.u.`, `18 mar 2025`, `33,55 €`). | typing query (`appstore_es_08.png`), results filled, empty search results, filter sheet open |
| S07 | Estadísticas y Análisis de Gastos | `/analytics` (Tab 3 del Bottom Dock) | Analizar el gasto acumulado por período, identificar las tiendas más visitadas/caras y el desglose mensual y por categoría. | Título centrado `Estadísticas`, `SegmentedPeriodSelector` (`Este mes`, `Este año`, `Todo`), `KpiSummaryRow` (3 métricas con icono circular: `Tickets`, `Total gastado`, `Promedio`), sección `Tiendas` (`Tienda más visitada` con badge numérico, `Tienda más cara` con importe), sección `Gastos por mes` (filas `MM/YYYY` + importe azul), gráficos por categoría. | filled (`S02-expense-analytics.png`), empty period, switching period tab |
| S08 | Historial y Comparador de Precios | `/products/:normalizedName/history` (tap sobre un producto en S05) | Mostrar la evolución temporal del precio de un producto específico, comparar cuánto cuesta en distintos supermercados y activar alertas de bajada. | Header con nombre del producto normalizado, badge de variación (`%` subida/bajada), gráfico de línea temporal de precios, comparativa por tienda (`Tienda`, `Último precio`, `Fecha`), toggle de alerta de bajada de precio. | single-store history, multi-store comparison, price drop alert active |
| S09 | Presupuestos y Alertas | `/budgets` (desde S07 o ajustes) | Configurar límites de gasto mensual global y por categoría, visualizando barras de progreso y recibiendo alertas antes de superar el límite. | Card de presupuesto mensual total, lista de categorías (Supermercado, Restaurante, Gasolinera, etc.) con barra de progreso porcentual, modal de edición de límite en `€` y umbral de alerta (`80%` / `100%`). | empty (sin presupuesto), under budget, warning (>80%), over budget (>100%) |
| S10 | Perfil, Ajustes y Exportación CSV | `/settings` (tap en Avatar `G` en S02) | Gestionar la cuenta, cambiar idioma (ES/EN), gestionar suscripción Freemium/Pro, exportar gastos a CSV/PDF para el contable y eliminar cuenta. | Tarjeta de usuario (nombre, correo), selector de idioma (`Español` / `English`), módulo `Exportar Gastos` (selector de mes/categoría -> CSV/PDF), estado de plan, botón `Cerrar sesión` y botón destructivo `Eliminar cuenta` (con confirmación). | default, exporting file share sheet, delete account confirmation modal |

## Flows

```
F01 Escaneo con IA, verificación y guardado de ticket (Core Loop)
    S02 Inicio -> S03 Escáner IA -> S04 Editar/Revisar Ticket -> S05 Detalles del Ticket (o S02 Inicio actualizado)
    happy path clicks: 3 (Tap botón central Escáner -> Captura automática/1 tap -> Tap check '✓' para guardar)
    edge: sin conexión a internet (bloquea escaneo IA y avisa que requiere nube), ticket arrugado/borroso con lectura parcial, permiso de cámara denegado, timeout del proveedor IA primario (failover transparente de Gemini a GPT-5 mini).

F02 Consulta de historial de precios desde un ticket
    S02 Inicio -> S05 Detalles del Ticket -> S08 Historial y Comparador de Precios
    happy path clicks: 2 (Tap en ticket de la lista -> Tap en línea de producto ej. "ac. oliva suave 1l")
    edge: producto comprado por primera vez (solo 1 punto de datos, sin tendencia todavía), mismo producto con nombres ligeramente distintos entre comercios (requiere normalización semántica IA).

F03 Búsqueda y filtrado rápido de tickets antiguos
    S02 Inicio -> S06 Buscador de Tickets -> S05 Detalles del Ticket
    happy path clicks: 3 (Tap icono lupa -> Escribir comercio/producto ej. "tedi" -> Tap en resultado)
    edge: sin resultados para el término buscado, búsqueda funcionando 100% offline sobre caché local.

F04 Análisis de estadísticas mensuales y control de presupuestos
    S02 Inicio -> S07 Estadísticas -> S09 Presupuestos y Alertas
    happy path clicks: 2 (Tap icono gráfico en Bottom Dock -> Tap en período "Este mes" / "Este año" / "Todo" o configurar límite)
    edge: usuario nuevo con 0 tickets (estado vacío en KPIs), mes sin gastos registrados, alerta disparada al superar el 80% o 100% del límite mensual.

F05 Exportación de gastos para autónomos / contabilidad
    S02 Inicio -> S10 Perfil y Ajustes -> S10 Modal Exportar CSV/PDF
    happy path clicks: 3 (Tap Avatar en S02 -> Tap "Exportar gastos a CSV" -> Seleccionar mes/categoría y compartir archivo)
    edge: rango seleccionado sin tickets, caracteres especiales/acentos en CSV (codificación UTF-8 con BOM para Excel).

F06 Registro, inicio de sesión y eliminación de cuenta (RGPD / App Store Policy)
    S01 Iniciar Sesión -> S02 Inicio -> S10 Perfil y Ajustes -> Confirmar Eliminar Cuenta -> S01
    happy path clicks: 2 para login con Google/Apple; 4 para eliminar cuenta (según Privacy Policy)
    edge: cancelación de OAuth a mitad de flujo, credenciales inválidas, borrado permanente en cascada de tickets en la nube y caché local.
```

## Components

| component | variants | states | used on |
| --- | --- | --- | --- |
| `FloatingBottomDock` | 3 ítems: `Home` (icono casa), `Scan` (FAB central circular azul `#4F6BFF` con icono visor), `Analytics` (icono barras) | tab 1 active, tab 3 active, scanner pressed | S02, S07 |
| `PrimaryGradientButton` | full-width con gradiente violeta-azul (`#6E3AFF` -> `#3B82F6`), pill small (`+ Añadir`) | default, pressed, disabled, loading spinner | S01, S04, S09, S10 |
| `OAuthButton` | `Google` (fondo blanco, texto negro, logo G), `Apple` (fondo blanco, texto negro, logo Apple) | default, pressed, loading | S01 |
| `DarkTextField` | estándar, contraseña (con icono ojo), numérico decimal (cantidad, peso, precio), fecha (`DD/MM/YYYY`) | empty, focused, filled, error, read-only | S01, S04, S09 |
| `EditableLineItemCard` | tarjeta con borde sutil redondeado, índice `#N`, botón papelera roja, 1 campo nombre + grid 2x2 (`Cantidad`, `Precio unitario`, `Peso (kg)`, `Precio por kg`) + `Precio total` | default, editing, validation error | S04 |
| `ProductLineCard` | fila compacta oscura (`#18181B`), título producto a la izquierda, subtítulo `Cantidad: N`, precio en azul (`#5B7FFF`) a la derecha | default, pressed (abre historial de precios) | S05 |
| `ReceiptSummaryCard` | fila de ticket con nombre de comercio en negrita, fecha debajo (`18 mar 2025`), importe total en azul a la derecha | default, pressed | S02, S06 |
| `SegmentedPeriodSelector` | 3 pestañas (`Este mes`, `Este año`, `Todo`) con indicador activo tipo pill oscuro azulado (`#1E243B`) y texto azul | tab selected, unselected | S07 |
| `KpiSummaryCard` | contenedor horizontal con 3 columnas: icono circular azul + valor numérico en blanco + etiqueta gris (`Tickets`, `Total gastado`, `Promedio`) | filled, zero/empty | S07 |
| `StoreStatGroupCard` | tarjeta agrupada con divisor horizontal interno: `Tienda más visitada` (con pill contador azul) y `Tienda más cara` (con importe en azul) | filled, empty | S07 |
| `DocumentCameraOverlay` | barra superior translúcida (`Cancelar`, `Flash`, `Filtro`, `Automático`), malla de perspectiva azul sobre el papel, disparador circular blanco | searching document, locked on document, capturing | S03 |
| `SearchBarInput` | barra redondeada oscura con icono lupa, texto editable, botón `×` para limpiar y botón anexo de filtros | empty, typing, filled | S06 |

## Inferred data model

```
User              id (uuid), email, display_name, avatar_url, preferred_locale ('es' | 'en'),
                  currency_code (default 'EUR'), plan_tier ('free' | 'pro'), created_at
                  evidence: S01 login fields, S02 greeting "Hola de nuevo, Leandro Gartner" & avatar "G", FAQ idioma/moneda, Privacy Policy
                  confidence: high

Store             id (uuid), user_id, raw_name (e.g. "TEDI Comercio S.L.U."), normalized_name (e.g. "tedi comercio s.l.u."),
                  category_id, address (nullable, e.g. "Calle Gregorio Marañón 12, 07007 Palma de Mallorca"), tax_id (nullable)
                  evidence: S03 physical receipt header, S06 search result "tedi comercio s.l.u.", S07 "Tienda más visitada: supermercado s.a."
                  confidence: high

Category          id (uuid), user_id (nullable for system defaults), name_es, name_en, icon_name, color_hex
                  evidence: Landing page & App Store description ("gastos organizados por categoría: supermercados, gasolineras, restaurantes")
                  confidence: high

Receipt (Ticket)  id (uuid), user_id, store_id, category_id, purchase_date (date, e.g. 2025-03-18),
                  total_amount (decimal, e.g. 33.55), currency (string, e.g. 'EUR'),
                  tax_breakdown (jsonb: [{rate: 21, net: 27.15, vat: 5.70, gross: 32.85}, {rate: 10, net: 0.64, vat: 0.06, gross: 0.70}]),
                  payment_method (nullable string, e.g. 'Tarjeta EC'), is_deductible (boolean),
                  ai_provider_used ('vertex_gemini' | 'openai_gpt5_mini' | 'manual'), synced_at, created_at
                  evidence: S03 receipt text (IVA 21%, IVA 10%, Tarjeta EC), S04 "Fecha 18/3/2025", S06 "33,55 €", Privacy Policy AI section
                  confidence: high

ReceiptItem       id (uuid), receipt_id, line_index (int, #1, #2...), raw_name (e.g. "ac. oliva suave 1l"),
                  normalized_product_id (uuid), quantity (decimal, default 1), unit_price (decimal, e.g. 3.50),
                  weight_kg (decimal, default 0.00), price_per_kg (decimal, default 0.00),
                  total_price (decimal, e.g. 3.50)
                  evidence: S04 Editar Ticket fields (Nombre, Cantidad, Precio unitario, Peso (kg), Precio por kg, Precio total), S05 Detalles del Ticket
                  confidence: high

ProductCatalog    id (uuid), user_id, canonical_name (e.g. "Aceite de oliva suave 1L"), category_id,
                  is_favorite (boolean), price_alert_enabled (boolean), target_price (nullable decimal),
                  last_seen_price (decimal), lowest_seen_price (decimal), lowest_price_store_id (uuid)
                  evidence: S05 hint "Toca un producto para ver comparación de precios", FAQ & App Store "Historial de precios inteligente y alertas cuando baja"
                  confidence: medium (la estructura de normalización es inferida de la funcionalidad de comparación entre tiendas)

Budget            id (uuid), user_id, category_id (nullable para presupuesto global mensual),
                  monthly_limit (decimal), alert_threshold_percent (int, default 80), is_active (boolean)
                  evidence: Landing page & App Store ("poner límites de gasto por categoría y recibir alertas antes de pasarte del presupuesto")
                  confidence: medium
```

Relationships:
- `User 1-n Receipt`, `User 1-n Store`, `User 1-n Budget`, `User 1-n ProductCatalog`
- `Store 1-n Receipt`
- `Category 1-n Receipt`, `Category 1-n Budget`, `Category 1-n ProductCatalog`
- `Receipt 1-n ReceiptItem` (borrado en cascada al eliminar el ticket en S05)
- `ProductCatalog 1-n ReceiptItem` (permite construir la serie temporal de precios de un mismo producto a través de múltiples tickets y tiendas)

## Feature matrix

See `features.csv`. Must: 15, should: 8, could: 5, skip: 3.

## Out of scope (cannot or should not be cloned)

- **Identidad de marca, logotipos y activos propietarios:** El nombre comercial "Smart Tickets", el dominio `smartticketsapp.com`, los textos literales de marketing y las capturas en `replica/screens/` no se reutilizan en producción (se aplicará `/replica-brand` y Design System propio en Flutter).
- **Datos históricos o catálogo privado de usuarios:** La base de datos de comercios/precios acumulada por los usuarios reales de Smart Tickets es privada; nuestro clon construirá el historial de precios dinámicamente a partir de los tickets escaneados por cada usuario (o mediante un catálogo semilla propio).
- **Acuerdos empresariales directos con Google Ireland / OpenAI Ireland:** Los DPA (Data Processing Addenda) específicos suscritos por `lghdeveloper` son contratos privados; nosotros conectaremos nuestras propias claves de API de Gemini / OpenAI bajo nuestra propia cuenta cloud.

## Size

Screens: 10, flows: 6, entities: 7. Hard parts:
1. **Pipeline de escaneo y extracción estructurada con IA (< 3s):** Recorte/perspectiva de cámara en móvil, compresión de imagen y prompt estructurado (JSON Schema) con Gemini Flash / GPT-4o-mini capaz de extraer líneas con cantidad, peso (`kg`), precio/kg, precio unitario y desglose de IVA sin alucinar totales.
2. **Normalización semántica de productos para el Historial de Precios:** Emparejar descripciones abreviadas de tickets distintos (ej. `"ac. oliva suave 1l"` vs `"ACEITE OLIVA 0.4 1L"`) hacia una misma entidad `ProductCatalog` para que la comparativa entre supermercados y las alertas de bajada funcionen con precisión.
3. **Arquitectura Offline-First con sincronización en la nube:** Almacenamiento local reactivo (SQLite / Drift / Isar en Flutter) para que la consulta de tickets, búsqueda (`S06`) y estadísticas (`S07`) funcionen instantáneamente sin conexión (tal como promete su FAQ), sincronizando con el backend cuando haya red.

Size: **M** (unas pocas semanas para un MVP comercial completo en Flutter con Clean Architecture y backend serverless).
