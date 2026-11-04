# Architecture: SmartTickets (a rebuild of Smart Tickets's core features)

## Stack

| layer | choice | why |
| --- | --- | --- |
| mobile & web app | **Flutter 3.x (Dart 3)** + Clean Architecture (`BLoC`, `GoRouter`, `get_it`, `fpdart`) | Un único código nativo a 60/120fps para iOS y Android en `output/SmartTickets/`, alineado al 100% con el protocolo AMG v2.4 de la fábrica (`Slivers`, `Result/Either`, `Zero-Hardcode`). |
| local offline db | **Drift (SQLite tipado en Flutter)** | Garantiza que el listado de tickets (`S02`), el buscador (`S06`) y las estadísticas (`S07`) funcionen instantáneamente sin conexión, como exige el FAQ. |
| cloud database | **PostgreSQL en Supabase** (`pg_trgm`, `pgcrypto`) | Base de datos relacional única, gestionada, con índices GIN trigram para normalización de productos y Row-Level Security (RLS) nativo. |
| auth | **Supabase Auth** (Google OAuth, Sign in with Apple, Email/Password) | Cubre exactamente las 3 opciones vistas en `S01` (`appstore_es_01.png` / `02.png`) y emite JWT verificados por RLS. |
| AI OCR pipeline | **Supabase Edge Functions (Deno)** -> **Gemini 2.5 Flash (Structured Outputs)** + fallback **OpenAI `gpt-4o-mini`** | Procesa la imagen del ticket de forma efímera en `< 3s` devolviendo un JSON estricto con comercio, fecha, desglose de IVA y líneas (`cantidad`, `peso_kg`, `precio_kg`, `total`), sin exponer API keys en el cliente móvil. |
| files / storage | **Supabase Storage** (bucket privado `receipt-images` con políticas RLS por `user_id`) | Almacenamiento opcional/efímero de la foto original del ticket para auditorías fiscales de autónomos. |
| payments | **RevenueCat** (iOS StoreKit 2 / Google Play Billing) + **Stripe Billing** (Web/B2B) | Gestiona el tier Freemium/Pro y sincroniza el estado `plan_tier` en `profiles` vía webhook. |
| notifications & email | **Firebase Cloud Messaging (FCM)** + **Resend** | Push notifications cuando un producto favorito baja de precio o un presupuesto supera el 80%, y correos transaccionales/exportaciones. |
| jobs | **Supabase Cron (`pg_cron` + `pg_net`)** | Ejecuta tareas programadas (reseteo mensual de cuota de escaneos gratuitos, limpieza de imágenes huérfanas y resumen mensual) sin servidores adicionales. |

## Schema

Tables: **7** (`profiles`, `categories`, `stores`, `product_catalog`, `receipts`, `receipt_items`, `budgets`).
Access rules: **PostgreSQL Row-Level Security (RLS)** activado en las 7 tablas (`auth.uid() = user_id`), más índices únicos parciales para evitar duplicados de tickets y presupuestos.

Ver el DDL completo con triggers, índices GIN trigram y políticas RLS en [schema.sql](file:///c:/Users/javir/.gemini/antigravity/scratch/amg-flutter-factory/output/SmartTickets/replica/schema.sql).

### Restricciones duras resueltas en Base de Datos (`schema.sql`)
1. **Dinero sin errores de coma flotante:** Todos los importes se almacenan en céntimos enteros (`total_cents`, `unit_price_cents`, `price_per_kg_cents`, `monthly_limit_cents`) acompañados de columna `currency` (`ISO-4217`, por defecto `'EUR'`).
2. **Idempotencia ante doble escaneo (`idx_receipts_user_fingerprint`):** Índice único sobre `(user_id, receipt_fingerprint)` para impedir que un doble tap o reintento de red duplique el gasto mensual.
3. **Unicidad de tiendas y catálogo normalizado por usuario:** `uq_stores_user_normalized (user_id, normalized_name)` y `uq_product_catalog_user_key (user_id, normalized_key)` permiten hacer `UPSERT` atómico al guardar un ticket y alimentar el historial de precios sin condiciones de carrera.
4. **Presupuestos sin colisiones (`idx_budgets_user_global`, `idx_budgets_user_category`):** Índices únicos parciales garantizan exactamente un presupuesto global (`category_id is null`) y a lo sumo un presupuesto por categoría para cada usuario.
5. **Borrado RGPD en 1 sola operación (`on delete cascade`):** Eliminar la fila del usuario en `auth.users` / `profiles` borra en cascada todos sus `receipts`, `receipt_items`, `stores`, `product_catalog` y `budgets`.

## API

Una tabla por cada flujo identificado en `replica/recon.md`.

### F01 — Escaneo con IA, verificación y guardado de ticket (Core Loop)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `POST /functions/v1/extract-receipt` | Recibe la imagen comprimida del ticket, invoca Gemini Structured Outputs (o fallback OpenAI) de forma efímera y devuelve el borrador estructurado sin guardar aún en DB. | Authenticated user (`free` dentro de cuota o `pro`) | `multipart/form-data` o JSON `{ image_base64, locale, currency_hint, idempotency_key }` | `{ merchant_name, purchase_date, currency, tax_breakdown[], items: [{ raw_name, normalized_name, quantity, unit_price_cents, weight_kg, price_per_kg_cents, total_price_cents }], total_cents, receipt_fingerprint }` | F01 (`S03 -> S04`) |
| `POST /rest/v1/rpc/save_verified_receipt` | Guarda en una única transacción el ticket revisado en `S04`, sus líneas en `receipt_items`, hace upsert de `stores` y `product_catalog`, y evalúa alertas de presupuesto/bajada de precio. | Authenticated user (RLS `auth.uid()`) | `{ merchant_name, purchase_date, category_id, currency, total_cents, tax_breakdown, receipt_fingerprint, items[] }` | `{ receipt_id, store_id, budget_warning_triggered, price_drops_detected[] }` | F01 (`S04 -> S05/S02`) |
| `PATCH /rest/v1/receipts?id=eq.:id` | Actualiza fecha, comercio o categoría de un ticket existente y reemplaza/edita sus líneas. | Owner (`user_id = auth.uid()`) | `{ purchase_date, merchant_name, category_id, total_cents }` | `Receipt` actualizado | F01 (`S04`) |
| `DELETE /rest/v1/receipts?id=eq.:id` | Elimina un ticket (y sus `receipt_items` en cascada) y recalcula métricas de la tienda. | Owner (`user_id = auth.uid()`) | `id` (UUID) | `204 No Content` | F01 / F02 (`S05`) |

### F02 — Consulta de historial y comparador de precios por producto

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /rest/v1/receipts?id=eq.:id&select=*,receipt_items(*)` | Obtiene el detalle de un ticket y todas sus líneas ordenadas por `line_index`. | Owner (`user_id = auth.uid()`) | `id` (UUID) | `Receipt` + `ReceiptItem[]` | F02 (`S05`) |
| `GET /rest/v1/rpc/get_product_price_history` | Devuelve la serie temporal de precios de un producto normalizado y la comparativa del último precio por cada supermercado/tienda. | Owner (`user_id = auth.uid()`) | `{ product_catalog_id }` | `{ canonical_name, lowest_price_cents, highest_price_cents, timeline: [{ date, unit_price_cents, price_per_kg_cents, store_name }], by_store: [{ store_name, last_price_cents, last_date }] }` | F02 (`S05 -> S08`) |
| `PATCH /rest/v1/product_catalog?id=eq.:id` | Activa/desactiva la alerta de bajada de precio (`price_alert_enabled`) o marca el producto como favorito. | Owner (`user_id = auth.uid()`) | `{ is_favorite, price_alert_enabled, target_price_cents }` | `ProductCatalog` actualizado | F02 (`S08`) |

### F03 — Búsqueda y filtrado rápido de tickets antiguos

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /rest/v1/rpc/search_receipts` | Busca tickets por texto libre (nombre de tienda, notas o nombre de cualquier producto dentro del ticket vía `pg_trgm` + `tsvector`), rango de fechas y categoría. Nota: en móvil se ejecuta primero contra Drift (SQLite local) en `< 10ms`. | Owner (`user_id = auth.uid()`) | `{ query, category_id?, date_from?, date_to?, limit, offset }` | `ReceiptSummary[]` | F03 (`S02 -> S06`) |

### F04 — Estadísticas mensuales y control de presupuestos

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /rest/v1/rpc/get_analytics_summary` | Calcula los KPIs de `S07` para el período (`month`, `year`, `all`): total tickets, total gastado, promedio por ticket, tienda más visitada, tienda más cara, gasto por mes (`MM/YYYY`) y gasto por categoría. | Owner (`user_id = auth.uid()`) | `{ period: 'month' \| 'year' \| 'all', reference_date }` | `{ ticket_count, total_spent_cents, avg_ticket_cents, most_visited_store, most_expensive_store, monthly_series[], category_series[] }` | F04 (`S07`) |
| `GET /rest/v1/budgets?select=*,categories(*)` | Lista los presupuestos activos del usuario junto con el gasto acumulado del mes actual. | Owner (`user_id = auth.uid()`) | — | `BudgetWithSpend[]` | F04 (`S09`) |
| `POST /rest/v1/budgets` (Upsert) | Crea o actualiza un límite mensual global o por categoría y su umbral de alerta (`80%`). | Owner (`user_id = auth.uid()`) | `{ category_id, monthly_limit_cents, alert_threshold_percent }` | `Budget` | F04 (`S09`) |

### F05 — Exportación contable para autónomos (CSV / PDF)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `POST /functions/v1/export-expenses` | Genera un archivo CSV (UTF-8 con BOM para Excel) o informe PDF con todos los tickets del rango/categoría, incluyendo fecha, comercio, NIF (`tax_id`), base imponible, desglose de IVA (`21%`, `10%`, `4%`) y total. | Owner (`user_id = auth.uid()`) | `{ date_from, date_to, category_id?, deductible_only?, format: 'csv' \| 'pdf' }` | Archivo descargable (`text/csv` o `application/pdf`) | F05 (`S10`) |

### F06 — Autenticación, sincronización y borrado de cuenta (RGPD)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `POST /auth/v1/token` / OAuth | Inicio de sesión con Google, Apple o Email/Contraseña. | Public | Credenciales / OAuth ID Token | `{ access_token, refresh_token, user }` | F06 (`S01 -> S02`) |
| `POST /functions/v1/delete-account` | Borra los objetos del usuario en Supabase Storage (`receipt-images/:user_id/*`), cancela suscripciones activas y elimina el usuario en `auth.users` (disparando `ON DELETE CASCADE` en las 7 tablas). | Authenticated user | `{ confirm: "DELETE" }` | `{ deleted: true }` | F06 (`S10 -> S01`) |

### Webhooks & Background Jobs

- **Webhooks in:**
  - `POST /functions/v1/webhooks/revenuecat` — Recibe eventos `INITIAL_PURCHASE`, `RENEWAL`, `EXPIRATION` verificados por firma y actualiza `profiles.plan_tier` (`'free'` | `'pro'`).
- **Webhooks out:** Ninguno requerido en MVP.
- **Jobs (`pg_cron`):**
  - `reset-monthly-scan-quota` (`0 0 1 * *` — día 1 de cada mes a las 00:00 UTC): resetea `monthly_scan_count = 0` en `public.profiles`.
  - `cleanup-orphan-receipt-images` (`0 3 * * *` — diario a las 03:00 UTC): elimina imágenes temporales de Storage cuyos borradores no fueron confirmados tras 24h.

## The parts that bite

- **Time zones & fechas de tickets:** Los tickets físicos traen una fecha impresa local (`18/3/2025`) sin zona horaria. Guardamos `purchase_date` como `DATE` puro para agrupar gastos por mes (`5/2022`, `8/2022`, `9/2022` en `S07`) sin que un cambio de huso horario mueva un ticket del día 1 al mes anterior, y `created_at`/`synced_at` como `timestamptz` en UTC.
- **Idempotency (doble tap al guardar o reintento de red):** El cliente genera un `receipt_fingerprint` determinista (`sha256(user_id + merchant_normalized + purchase_date + total_cents + item_count)`). El índice único `idx_receipts_user_fingerprint` impide duplicar el ticket si la red cae y el móvil reintenta.
- **Race conditions en estadísticas de tienda y precios mínimos:** La actualización de `stores.visit_count`, `stores.total_spent_cents` y `product_catalog.lowest_seen_price_cents` ocurre dentro de la función transaccional `save_verified_receipt` en PostgreSQL, nunca sumando contadores desde el cliente móvil.
- **Rate limits & fallos del proveedor de IA:** La Edge Function `extract-receipt` aplica un timeout de `4.5s` a Gemini 2.5 Flash; si devuelve `429`/`5xx` o supera el tiempo, hace failover automático en la misma petición a `gpt-4o-mini` (tal como describe la Privacy Policy de la app original).
- **File size limits (fotos de cámara móvil de 12–48 MP):** Subir un RAW/HEIC de 15 MB por red móvil rompe el objetivo de `< 3s`. El cliente Flutter redimensiona y comprime la imagen recortada a `max 1600px` de lado mayor en JPEG `quality: 82` (`~180–300 KB`) en un `Isolate` antes de enviarla a la Edge Function.
- **Search (normalización de abreviaturas de supermercado):** Los tickets usan abreviaturas crípticas (`"ac. oliva suave 1l"`, `"aldi huevo l, 12u"`). Durante `extract-receipt`, el prompt de IA devuelve tanto `raw_name` (exacto del ticket) como `normalized_name` canónico, y PostgreSQL indexa ambos con `pg_trgm` (`gin_trgm_ops`) para búsquedas tolerantes a erratas.
- **Offline-first:** La base de datos local **Drift (SQLite)** en Flutter actúa como *Single Source of Truth* para la UI (`S02`, `S05`, `S06`, `S07`). Si el usuario edita o borra un ticket sin conexión, se encola una mutación local (`sync_queue`) que se sincroniza con Supabase al recuperar red; solo el botón de escaneo con IA (`S03`) exige conexión activa.
- **Multi-tenancy & privacidad efímera:** Cumpliendo su promesa de privacidad, la Edge Function envía a Vertex AI / OpenAI únicamente los bytes de la imagen del ticket y un `request_id` anónimo, jamás el `email`, `display_name` ni `user_id` del usuario.
- **GDPR & App Store Account Deletion:** Apple exige que toda app con creación de cuenta incluya borrado completo in-app (`S10`). La función `delete-account` purga Storage + Auth + todas las tablas por `ON DELETE CASCADE` de forma inmediata e irreversible.

## Build order

Siguiendo la gobernanza de `amg-flutter-factory`, todo el código se implementará en `output/SmartTickets/` con Clean Architecture (`domain/`, `data/`, `presentation/`).

1. **Milestone 1 — Vertical Slice (End-to-End Core Loop):**
   - **Objetivo:** Iniciar sesión, capturar/seleccionar foto de un ticket, extraer líneas con IA (o mock estructurado), revisarlas en el editor línea por línea (`#1`, `#2` con cantidad, peso y precio), guardar en DB local + Supabase y verlo en la lista de inicio y en detalles.
   - **Screens:** `S01` (Auth), `S02` (Home + `FloatingBottomDock`), `S03` (Escáner IA), `S04` (Editar Ticket), `S05` (Detalles del Ticket).
   - **Tables:** `profiles`, `categories`, `stores`, `receipts`, `receipt_items`.
   - **Routes:** `POST /auth/v1/token`, `POST /functions/v1/extract-receipt`, `POST /rest/v1/rpc/save_verified_receipt`, `GET /rest/v1/receipts`.

2. **Milestone 2 — Must-Haves (Búsqueda, Analítica y Modo Offline):**
   - **Objetivo:** Completar todas las funciones `must` de `features.csv`: buscador instantáneo por comercio/producto, dashboard de estadísticas con selector (`Este mes`, `Este año`, `Todo`), tarjetas KPI (`Tickets`, `Total gastado`, `Promedio`), insights de tiendas (`Tienda más visitada`, `Tienda más cara`), desglose mensual y caché offline completa con Drift.
   - **Screens:** `S06` (Buscador de Tickets), `S07` (Estadísticas).
   - **Tables:** Índices GIN en `receipts`, `stores` y `receipt_items` + tablas espejo en Drift SQLite.
   - **Routes:** `GET /rest/v1/rpc/search_receipts`, `GET /rest/v1/rpc/get_analytics_summary`, `DELETE /rest/v1/receipts`.

3. **Milestone 3 — Should-Haves (Historial de Precios, Presupuestos, Exportación CSV y Ajustes):**
   - **Objetivo:** Al tocar un producto en `S05`, abrir su evolución de precios y comparativa entre supermercados (`S08`); configurar límites de gasto mensual/categoría con alertas (`S09`); exportar gastos a CSV/PDF para autónomos, cambiar idioma ES/EN y eliminar cuenta (`S10`).
   - **Screens:** `S08` (Historial y Comparador de Precios), `S09` (Presupuestos y Alertas), `S10` (Perfil, Ajustes y Exportación CSV).
   - **Tables:** `product_catalog`, `budgets`.
   - **Routes:** `GET /rest/v1/rpc/get_product_price_history`, `PATCH /rest/v1/product_catalog`, `GET/POST /rest/v1/budgets`, `POST /functions/v1/export-expenses`, `POST /functions/v1/delete-account`.

4. **Milestone 4 — Could-Haves & Fixes from `/replica-entrepreneur`:**
   - **Objetivo:** Desglose fiscal automático de IVA (`21%`, `10%`, `4%`) para la declaración trimestral de autónomos, visor de foto original adjunta al ticket, detección de tickets duplicados y mejoras competitivas detectadas en reseñas de usuarios reales.
