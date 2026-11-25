# 🏛️ Kesta (SmartTickets) — Reglas Locales del Proyecto (`output/SmartTickets/`)

Este directorio contiene la aplicación Flutter **Kesta**, construida bajo la **AMG Flutter Software Factory v2.4** y el flujo **Replica Pack**.

## 1. Reglas y Gobernanza Obligatorias (SSoT en la raíz de la fábrica)
Antes de planificar, auditar o implementar cualquier cambio no trivial, es **OBLIGATORIO** consultar la Única Fuente de Verdad en `../../.agents/` (prohibido duplicar `.agents/` en este directorio):
1. **Reglas Globales de Ingeniería (AMG v2.4):** [`antigravity_global_rules.md`](../../.agents/rules/antigravity_global_rules.md)
2. **Estatuto de Gobernanza y 7 Super-Agentes:** [`gobernanza/SKILL.md`](../../.agents/skills/gobernanza/SKILL.md)
3. **Regla Visual del Proyecto (SmartTickets / Kesta):** [`smart_tickets_design_rules.md`](../../.agents/rules/projects/smart_tickets_design_rules.md)
4. **Vacunas Técnicas (Knowledge Base):** [`knowledge_base/README.md`](../../knowledge_base/README.md)

## 2. Artefactos de Referencia y Arquitectura
- **Recon Map:** [`replica/recon.md`](./replica/recon.md) y [`replica/features.csv`](./replica/features.csv)
- **Arquitectura y Esquema SQL:** [`replica/architecture.md`](./replica/architecture.md) y [`replica/schema.sql`](./replica/schema.sql)
- **Design System & Tokens (WCAG AA/AAA):** [`replica/design/tokens.json`](./replica/design/tokens.json), [`replica/design/tokens.css`](./replica/design/tokens.css) y [`replica/design/components.md`](./replica/design/components.md)

## 3. Estándares Innegociables en `output/SmartTickets/`
1. **Clean Architecture:** Separación estricta en `lib/core/`, `lib/features/<feature>/domain/`, `data/` y `presentation/`.
2. **Zero-Hardcode:** Todo color, radio y espaciado proviene de `lib/core/theme/app_colors.dart` y `lib/core/theme/app_tokens.dart` (sincronizados con `replica/design/tokens.json`).
3. **Pureza de BLoC y Slivers:** Ningún `BuildContext` ni widgets dentro de BLoCs; listas largas renderizadas con `CustomScrollView` + `Slivers`.
4. **Comandos Exclusivos de Directorio:** Ejecutar siempre `flutter pub get`, `dart analyze` y `flutter test` dentro de `output/SmartTickets/`.
5. **Pipeline de IA y Modelos Gemini:** Prohibido el uso de modelos deprecados (`gemini-2.5-*`). La extracción de tickets debe implementar la cascada activa validada (`gemini-flash-lite-latest` -> `gemini-3.5-flash` -> `gemini-3.5-flash-lite`) y verificar periódicamente la disponibilidad de endpoints antes de asumir compatibilidad.
6. **Delegación Real en Tareas `COMPLEX`:** Para features o refactors `COMPLEX`, abrir el workspace raíz `amg-flutter-factory` y delegar cada capa (`CORE`, `DATA`, `PRESENTATION`, `QA`) a subagentes aislados reales (`invoke_subagent` / `/teamwork`) con Paquete de Handoff Atómico (Zero-History).
