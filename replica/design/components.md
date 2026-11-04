# Component Specifications — SmartTickets (`output/SmartTickets/`)

All 12 components identified in `replica/recon.md`, mapped to semantic design tokens (`tokens.json` / `AppColors` & `AppTokens` in Flutter) with states, responsive rules, and accessibility (`Semantics`, focus rings, and screen-reader labels). Icons use open **Lucide / Material Rounded** equivalents — zero proprietary assets from the original app.

---

## 1. `FloatingBottomDock`
```
FloatingBottomDock
  variants  3-slot floating pill dock: Home (left), AI Scanner FAB (center elevated), Analytics (right)
  sizes     height 64px (FAB 56x56px protruding 8px vertically), max-width 320px centered at bottom (margin-bottom 20px)
  states    tab-0-active (Home), tab-2-active (Analytics), scanner-pressed (scale 0.95), offline-scanner-disabled
  tokens    dock bg surface (#1D1D20), border border (#2E2E36), shadow dock, radius pill (999px);
            center FAB bg accent (#4F67F0), icon on-accent (#FFFFFF), shadow fab;
            active tab icon accent-text (#7892FF), inactive tab icon text-muted (#A1A1AA)
  a11y      Semantics(container: true, role: navigation); each item has minimum 48x48dp touch target and explicit tooltip/label ("Inicio", "Escanear ticket con IA", "Estadísticas")
  used on   S02, S07
```

## 2. `PrimaryGradientButton`
```
PrimaryGradientButton
  variants  primary (solid accent / subtle indigo-blue gradient), pill-action (+ Añadir), danger (delete confirm), ghost
  sizes     sm 34px (pill-action), md 44px, lg 52px (full-width auth & primary CTA)
  states    default, hover, pressed (opacity 0.92), focus-visible (2px ring accent-text), disabled (opacity 0.45), loading (18px spinner + label preserved for screen readers)
  tokens    bg accent (#4F67F0), text on-accent (#FFFFFF), radius md (14px) or pill (999px), font base/600
  a11y      Semantics(button: true, enabled: !disabled); loading state announces "Procesando..." without dropping button focus
  used on   S01, S04, S09, S10
```

## 3. `OAuthButton`
```
OAuthButton
  variants  google (Continue with Google), apple (Continue with Apple)
  sizes     lg 52px full-width
  states    default, hover, pressed, focus-visible (2px ring accent-text), disabled, loading
  tokens    bg on-accent (#FFFFFF), text bg (#111113), radius md (14px), font base/600, icon gap space-3 (12px)
  a11y      Semantics(button: true, label: "Continuar con Google" | "Continuar con Apple"); contrast 17.17:1 (AAA)
  used on   S01
```

## 4. `DarkTextField`
```
DarkTextField
  variants  text, email, password (with visibility eye toggle), decimal (quantity, weight_kg, unit_price), date (DD/MM/YYYY picker trigger)
  sizes     md 48px height, lg 52px height (auth forms)
  states    empty, focused (1.5px border accent-text #7892FF), filled, error (1.5px border danger #F87171 + helper message below), read-only, disabled
  tokens    bg surface (#1D1D20) or bg (#111113) when nested inside a surface card, border border-input (#71717A, 3.48:1 UI pass), text text (#F4F4F6), placeholder text-muted (#A1A1AA), radius sm (8px) or md (14px), font sm/500
  a11y      Always paired with a visible top label (text-muted xs/500); password toggle button is 44x44dp with Semantics("Mostrar/Ocultar contraseña")
  used on   S01, S04, S09
```

## 5. `EditableLineItemCard`
```
EditableLineItemCard
  variants  standard (name + 2x2 grid: Cantidad, Precio unitario, Peso kg, Precio por kg + Precio total)
  sizes     full-width card, padding 16px (space-4), vertical gap 12px (space-3)
  states    default, editing-field, auto-calculating-total (quantity * unit_price or weight_kg * price_per_kg), validation-error (negative or missing price), deleting
  tokens    bg surface (#1D1D20), border border-input (#71717A) 1px, radius md (14px);
            header index (#1, #2) text sm/700; delete icon danger (#F87171); nested inputs bg (#111113)
  a11y      Group Semantics("Línea de producto #N"); delete icon has 44x44dp hit area and label "Eliminar producto #N"
  used on   S04
```

## 6. `ProductLineCard`
```
ProductLineCard
  variants  interactive (tappable row that opens S08 Price History), static
  sizes     min-height 68px, padding 16px horizontal x 14px vertical
  states    default, hover/pressed (bg surface-elevated #26262B), focus-visible
  tokens    bg surface (#1D1D20), radius md (14px);
            product title text base/500 (#F4F4F6); subtitle ("Cantidad: 1") text-muted xs/500 (#A1A1AA);
            amount right-aligned accent-text base/700 (#7892FF, mono tabular-nums)
  a11y      Single merged Semantics button ("ac. oliva suave 1l, Cantidad 1, 3,89 €. Toca para comparar historial de precios")
  used on   S05
```

## 7. `ReceiptSummaryCard`
```
ReceiptSummaryCard
  variants  default (merchant + date + total amount), with-category-badge
  sizes     min-height 72px, padding 16px
  states    default, pressed (bg surface-elevated), swipe-to-delete, offline-pending-sync (subtle cloud icon)
  tokens    bg surface (#1D1D20), radius md (14px);
            merchant name text base/600 (#F4F4F6); date text-muted xs/500 (#A1A1AA);
            total amount accent-text base/700 (#7892FF, tabular-nums)
  a11y      Merged Semantics button ("Ticket de tedi comercio s.l.u., 18 mar 2025, total 33,55 €")
  used on   S02, S06
```

## 8. `SegmentedPeriodSelector`
```
SegmentedPeriodSelector
  variants  3-option period bar ("Este mes", "Este año", "Todo")
  sizes     height 42px, full-width 3 equal columns
  states    selected (active pill), unselected, focus-visible
  tokens    container bg transparent; active pill bg surface-elevated (#26262B) with subtle accent tint, active label accent-text sm/600 (#7892FF);
            inactive label text-muted sm/500 (#A1A1AA); radius md (14px)
  a11y      Semantics(selected: isSelected, inMutuallyExclusiveGroup: true)
  used on   S07
```

## 9. `KpiSummaryCard`
```
KpiSummaryCard
  variants  3-column metric card (Tickets count, Total gastado, Promedio)
  sizes     padding 20px, circular icon badge 48x48px
  states    filled, empty-zero, loading-shimmer
  tokens    card bg surface (#1D1D20), radius lg (20px);
            icon circle bg surface-elevated (#26262B), icon fg accent-text (#7892FF);
            metric value text base/700 (#F4F4F6, tabular-nums); metric label text-muted xs/500 (#A1A1AA)
  a11y      Each column merges icon + value + label into one semantic summary node ("Total gastado: 316,35 €")
  used on   S07
```

## 10. `StoreStatGroupCard`
```
StoreStatGroupCard
  variants  grouped card with internal divider: Row 1 (Tienda más visitada + count badge) & Row 2 (Tienda más cara + total spent)
  sizes     padding 18px, internal divider 1px height
  states    filled, empty
  tokens    card bg surface (#1D1D20), radius lg (20px), divider border (#2E2E36);
            row overline text-muted xs/500 (#A1A1AA); store name text base/600 (#F4F4F6);
            visit badge bg surface-elevated (#26262B), text accent-text sm/700 (#7892FF, radius pill);
            amount accent-text base/700 (#7892FF)
  a11y      Two semantic rows announcing the insight label, store name, and metric value
  used on   S07
```

## 11. `DocumentCameraOverlay`
```
DocumentCameraOverlay
  variants  live-camera-viewfinder with top control bar, perspective quad overlay, filter chip, and bottom shutter
  sizes     full-screen viewport; top bar height 56px; shutter button 72x72px outer ring / 60x60px inner circle
  states    searching-edges, quad-locked (blue polygon overlay), capturing, ai-processing-overlay ("Extrayendo productos con IA..."), permission-denied
  tokens    top bar backdrop rgba(17,17,19,0.55); quad border accent (#4F67F0) 2px with 22% fill tint;
            shutter ring on-accent (#FFFFFF); hint pill bg rgba(17,17,19,0.68) text on-accent xs/500
  a11y      Live region announces when document edges are locked ("Documento detectado, listo para capturar")
  used on   S03
```

## 12. `SearchBarInput`
```
SearchBarInput
  variants  search field with leading magnifier icon, clear button (×), and companion circular filter button
  sizes     height 46px, filter button 46x46px circle
  states    empty, typing, filled, filter-active (accent badge dot)
  tokens    input bg surface (#1D1D20), radius pill (999px), text text sm/500 (#F4F4F6), icon text-muted (#A1A1AA);
            filter button bg surface (#1D1D20), radius pill (999px)
  a11y      Search input has textInputAction: TextInputAction.search; clear button has 44x44dp hit target ("Limpiar búsqueda")
  used on   S06
```
