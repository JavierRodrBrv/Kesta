# 🏛️ Kesta — Reglas Locales del Proyecto (`el directorio del proyecto`)

Este directorio contiene la aplicación Flutter **Kesta**, construida bajo el **Estatuto AMG v2.4** y el flujo **Replica Pack**.

## 1. Artefactos de Referencia y Arquitectura
- **Recon Map:** [`replica/recon.md`](./replica/recon.md) y [`replica/features.csv`](./replica/features.csv)
- **Arquitectura y Esquema SQL:** [`replica/architecture.md`](./replica/architecture.md) y [`replica/schema.sql`](./replica/schema.sql)
- **Design System & Tokens (WCAG AA/AAA):** [`replica/design/tokens.json`](./replica/design/tokens.json), [`replica/design/tokens.css`](./replica/design/tokens.css) y [`replica/design/components.md`](./replica/design/components.md)
- **Regla Visual del Proyecto:** [`../../.agents/rules/projects/kesta_design_rules.md`](../../.agents/rules/projects/kesta_design_rules.md)

## 2. Estándares Innegociables en `el directorio del proyecto`
1. **Clean Architecture:** Separación estricta en `lib/core/`, `lib/features/<feature>/domain/`, `data/` y `presentation/`.
2. **Zero-Hardcode:** Todo color, radio y espaciado proviene de `lib/core/theme/app_colors.dart` y `lib/core/theme/app_tokens.dart` (sincronizados con `replica/design/tokens.json`).
3. **Pureza de BLoC y Slivers:** Ningún `BuildContext` ni widgets dentro de BLoCs; listas largas renderizadas con `CustomScrollView` + `Slivers`.
4. **Comandos Exclusivos de Directorio:** Ejecutar siempre `flutter pub get`, `dart analyze` y `flutter test` dentro de `el directorio del proyecto`.
5. **Pipeline de IA y Modelos Gemini:** Prohibido el uso de modelos deprecados (`gemini-2.5-*`). La extracción de tickets debe implementar la cascada activa validada (`gemini-flash-lite-latest` -> `gemini-3.5-flash` -> `gemini-3.5-flash-lite`) y verificar periódicamente la disponibilidad de endpoints antes de asumir compatibilidad.
