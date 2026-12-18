# Especificación de Requisitos — Presupuesto "Otros" y Gastos Recurrentes Mensuales

- **Proyecto:** Kesta (`output/SmartTickets/`)
- **Complejidad:** `COMPLEX`
- **Versión objetivo tras QA y OK del Arquitecto:** `1.1.0+2`

---

## 1. Requisitos Funcionales (Notación EARS)

### R1 — Presupuesto de Categoría "Otros" (`other`)
- **R1.1 (Ubicuo):** El sistema DEBERÁ incluir la categoría `other` ("Otros Gastos" / "Other Expenses") en la lista de presupuestos mensuales de `S09`, con límite inicial de `10000` céntimos (100,00 €) y umbral de alerta por defecto del `80%`.
- **R1.2 (Ubicuo):** El sistema DEBERÁ contabilizar dentro del presupuesto `other` el gasto mensual de todos los tickets cuya categoría canónica sea `other` (incluyendo alias legados como `entertainment`).
- **R1.3 (Evento):** CUANDO el usuario edite el límite mensual del presupuesto `other`, el sistema DEBERÁ validar que sea mayor que `0`, persistir el nuevo valor en disco y actualizar las barras de progreso y estados (`normal`, `warning`, `overBudget`).

### R2 — Creación y Marcado de Gastos Recurrentes Mensuales
- **R2.1 (Evento):** CUANDO el usuario cree o edite un gasto en `S04` (`ReviewTicketScreen`), el sistema DEBERÁ ofrecer un interruptor ("Gasto recurrente mensual") para marcarlo como recurrente tomando el día de su fecha de compra (`1..31`).
- **R2.2 (Evento):** CUANDO el usuario pulse `+` en la pantalla dedicada `S12` (`RecurringExpensesScreen`, ruta `/recurring`), el sistema DEBERÁ mostrar un formulario rápido con **Nombre**, **Importe**, **Categoría**, **Día de cobro (1-31)** y **Deducible**, creando inmediatamente el gasto del mes actual dentro de una nueva serie recurrente activa.
- **R2.3 (Ubicuo):** El sistema DEBERÁ ofrecer accesos directos a `/recurring` desde la barra superior de `S02` (Inicio, junto a búsqueda) y desde la barra superior izquierda de `S07` (Estadísticas, simétrico al icono de Presupuestos).

### R3 — Generación Mensual Automática Idempotente
- **R3.1 (Evento):** CUANDO la aplicación inicialice (`initialize()`) o sincronice con la nube (`syncWithCloud()`), el sistema DEBERÁ evaluar todas las series recurrentes activas y generar automáticamente los registros faltantes desde el mes siguiente a la última ocurrencia hasta el mes calendario actual.
- **R3.2 (Estado):** MIENTRAS una serie recurrente tenga un día de cobro superior al número de días del mes objetivo (ej. día 31 en febrero), el sistema DEBERÁ ajustar la fecha al último día válido de ese mes (28 o 29).
- **R3.3 (Invariante):** El sistema NO DEBERÁ generar nunca más de una ocurrencia automática para la misma pareja `(recurringSeriesId, año, mes)`, tanto en caché local como en Supabase (`receipt_fingerprint` determinista).
- **R3.4 (Ubicuo):** Toda ocurrencia generada automáticamente DEBERÁ contabilizarse en `S02` (Inicio), `S07` (Estadísticas), `S09` (Presupuestos global y por categoría) y exportación CSV.

### R4 — Edición, Pausa y Visualización de Gastos Recurrentes
- **R4.1 (Evento):** CUANDO el usuario edite un gasto recurrente desde `S12` (nombre, importe, categoría, día o deducible), el sistema DEBERÁ aplicar los cambios al mes actual y futuros sin alterar los registros históricos de meses pasados.
- **R4.2 (Evento):** CUANDO el usuario pause o desactive una serie recurrente (desde `S12`, `S04` o `S05`), el sistema DEBERÁ marcar la serie como inactiva para detener futuras generaciones mensuales, conservando intactos los registros pasados.
- **R4.3 (Ubicuo):** Las tarjetas de tickets recurrentes en `S02` y la cabecera de `S05` DEBERÁN mostrar un distintivo visual de recurrencia (`Icons.repeat_rounded`).

### R5 — Calidad CI/CD
- **R5.1 (Evento):** CUANDO se ejecuten los workflows de GitHub Actions (`deploy_web.yml` y `release_android.yml`), el pipeline DEBERÁ ejecutar `dart analyze` y `flutter test` antes de compilar los artefactos de despliegue.

---

## 2. Criterios de Aceptación (Binarios: Pasa / No Pasa)
- [ ] **AC-01:** `S09` muestra 8 tarjetas de presupuesto (`global`, `supermarket`, `restaurant`, `shopping`, `fuel`, `services`, `health`, `other`) y el límite de `other` es editable y persistente.
- [ ] **AC-02:** Crear "Netflix · 20,00 € · día 18" en `S12` crea inmediatamente el registro del mes actual, suma en Home/Analytics/Presupuestos y aparece en `S12` en el total fijo mensual.
- [ ] **AC-03:** Ejecutar `materializeRecurringReceipts` en un mes futuro (incluyendo día 31 → febrero 28/29) genera exactamente 1 ticket por mes faltante; ejecutarlo repetidamente produce 0 duplicados.
- [ ] **AC-04:** Pausar una serie recurrente impide nuevas generaciones en meses posteriores sin eliminar ocurrencias previas.
- [ ] **AC-05:** Editar un gasto recurrente en `S12` actualiza la ocurrencia actual/futura y preserva los meses pasados intactos.
- [ ] **AC-06:** La migración `00002_recurring_expenses.sql` es retrocompatible con `v1.0.0` y se sincroniza correctamente con `SupabaseRestTicketRepository`.
- [ ] **AC-07:** Zero-Hardcode cumplido (ES y EN en `.arb`), `dart analyze` devuelve 0 warnings/errores y `flutter test` pasa al 100 %.
