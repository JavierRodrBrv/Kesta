# Replica Brand — Kesta (Complete Rebrand, Palette, Logo Brief, Voice & Clean Sweep)

Nothing launches under the original's identity. This document records the complete rebrand of our app into **Kesta** (`kesta_app` / `kestaapp.com`), grounded in the positioning angle from [`replica/fixes.md`](./fixes.md).

---

## 1. The Name: 20 Candidates -> Top 5 -> Recommended Pick

### Positioning Angle (from `replica/fixes.md`)
> **For** Spanish and LATAM households and *autónomos* **who** hate downloading a "free" AI receipt scanner only to hit a 1-ticket-per-month paywall, misordered scan dates, and missing tax breakdowns,
> **Kesta** gives you **30 free AI scans every month**, indexes every receipt by its true purchase date with proper currency formatting (`1.234,56 €`), tracks supermarket price drops item by item, and exports accountant-ready IVA spreadsheets in one tap.

### Initial 20 Candidates Across 5 Styles
- **Descriptive:** `Cesta Clara`, `ReciboJusto`, `GastoFiel`, `PrecioLupa`
- **Compound:** `Basketwise`, `Shelftrack`, `Vaultslip`, `Tallybox`
- **Invented:** **`Kesta`**, `Tallyo`, `Veriqo`, `Nuvio`, `Zentra`
- **Metaphor:** `Cesto` (*basket*), `Alacena` (*pantry*), `Báscula` (*scale*), `Faro` (*lighthouse*)
- **Verb / Action:** `Cuadra` (*balance the books*), `Desglosa` (*itemize*), `Anota` (*log*)

### Top 5 Filtered Candidates & Screening Checks (Run on `2026-11-02`)
All five pass the trademark similarity filter: **zero phonetic, visual, or conceptual overlap** with `Smart Tickets` or `lghdeveloper`.

| Check | Where | **1. Kesta *(Recommended)*** | **2. Cesto** | **3. Tallyo** | **4. Veriqo** | **5. Nuvio** |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Apple App Store (`ES`)** | `itunes.apple.com/search` (`2026-11-02`) | **0 exact matches** (`2026-11-02`) | 2 partial (`Dr. Cesto Lavanderia`, `ZC - HAZAS DE CESTO`) | 3 matches (`Tallyo: Cashbook & Receipts`, `Tallyo`) | 1 match (`Veriqo – Code Keeper`) | 2 matches (`Nuvio`) |
| **Apple App Store (`US`)** | `itunes.apple.com/search` (`2026-11-02`) | **0 exact matches** (`2026-11-02`) | 3 partial (`Cesto: Lista de Compras`, `Cestou!`) | 3 matches (`Tallyo: Cashbook & Receipts`) | 1 match (`Veriqo – Code Keeper`) | 1 match (`Nuvio`) |
| **Google Play** | Play Store search | **to run** (manual Play Console check before publishing) | **to run** | **to run** | **to run** | **to run** |
| **Domain DNS (`.com` / `app.com` / `.es`)** | DNS lookup (`2026-11-02`) | `kestaapp.com` & `kesta.es`: **NXDOMAIN (no DNS record found 2026-11-02)**; `kesta.com` resolves | `cesto.es`: **NXDOMAIN (`2026-11-02`)**; `cesto.com` & `cestoapp.com` resolve | `tallyo.com`, `tallyoapp.com`, `tallyo.es`: **NXDOMAIN (`2026-11-02`)** | `veriqo.com` & `veriqo.es` resolve | `nuvioapp.com`: **NXDOMAIN (`2026-11-02`)**; `nuvio.com` resolves |
| **GitHub Handle** | `github.com/<name>` (`2026-11-02`) | `github.com/kesta` taken (`HTTP 200`); use `kesta-app` (**to run**) | `github.com/cesto` taken (`HTTP 200`) | `github.com/tallyo` taken (`HTTP 200`) | `github.com/veriqo` taken (`HTTP 200`) | `github.com/nuvio` taken (`HTTP 200`) |
| **X / Instagram / TikTok Handles** | Social handle search | **to run** (`@kestaapp` / `@usekesta`) | **to run** | **to run** | **to run** | **to run** |
| **EU Trademark (Classes 9 & 42)** | `euipo.europa.eu` eSearch / TMview | **to run** (formal screening before commercial filing) | **to run** | **to run** | **to run** | **to run** |
| **US Trademark (Classes 9 & 42)** | `tmsearch.uspto.gov` | **to run** | **to run** | **to run** | **to run** | **to run** |
| **Canada & WIPO Global** | `ised-isde.canada.ca` & WIPO | **to run** | **to run** | **to run** | **to run** | **to run** |

> **Why `Kesta` wins:**
> 1. **Zero App Store collisions** in both Spain (`ES`) and the US (`0 exact matches` on `2026-11-02`), whereas `Tallyo` already has a direct competitor (`Tallyo: Cashbook & Receipts`).
> 2. **Both `kestaapp.com` and `kesta.es` returned `NXDOMAIN`** (no active DNS records on `2026-11-02`).
> 3. **Warm Spanish/Mediterranean resonance:** Evokes *cesta de la compra* (shopping basket) with a crisp, memorable initial `K` that is spelled effortlessly after hearing it once.

---

## 2. The New Palette: Forest Slate & Kesta Emerald (`0 Failing AA`)

Whereas the original app used cold *Obsidian Carbon + Electric Indigo/Blue* (`#111113` / `#4F67F0` / `#7892FF`), **Kesta** shifts to a completely different colour family: **Deep Forest Slate & Emerald Mint**, evoking fresh groceries, balanced ledgers, and financial clarity.

| Token Role | Kesta Hex | Visual Description | Contrast Verification (`contrast.py`) |
| :--- | :---: | :--- | :--- |
| `bg` | `#0F1210` | Deep Forest Slate background | Base canvas |
| `surface` | `#181D1A` | Pine Charcoal card surface | Card container |
| `surface-elevated` | `#212824` | Elevated Moss Slate active pill | Segmented pill & badge |
| `border` | `#2B342F` | Subtle Sage-Charcoal divider | Hairline divider |
| `border-input` | `#6C7A72` | Input & editable card border | **`4.19:1` PASS (`ui`)** on `bg`, **`3.79:1` PASS (`ui`)** on `surface` |
| `text` | `#F2F6F4` | Crisp Mint-White primary text | **`17.29:1` AAA** on `bg`, **`15.67:1` AAA** on `surface` |
| `text-muted` | `#9CAEA4` | Muted Sage secondary text | **`8.08:1` AAA** on `bg`, **`7.32:1` AAA** on `surface` |
| `accent` | `#0B8457` | Kesta Emerald primary button/FAB | **`4.72:1` AA** with `#FFFFFF` (`on-accent`), **`3.62:1` PASS (`ui`)** on `surface` |
| `accent-text` | `#38E29D` | Mint Ledger tabular currency text | **`11.25:1` AAA** on `bg`, **`10.19:1` AAA** on `surface` |
| `on-accent` | `#FFFFFF` | Pure White on Emerald CTA | **`4.72:1` AA** on `accent` |
| `danger` | `#F87171` | Coral Red destructive action | **`6.81:1` AA** on `bg`, **`6.17:1` AA** on `surface` |
| `success` | `#4ADE80` | Fresh Leaf price-drop indicator | **`10.82:1` AAA** on `bg`, **`9.80:1` AAA** on `surface` |
| `warning` | `#FBBF24` | Amber Gold 80% budget threshold | **`11.29:1` AAA** on `bg`, **`10.23:1` AAA** on `surface` |

- **Verification Command:** `python C:\Users\javir\.gemini\config\skills\replica-design\contrast.py output/SmartTickets/replica/design/tokens.json` -> **`19 pairs, 0 failing AA` (`11 AAA`, `4 AA`, `4 UI PASS`)**.

---

## 3. Logo Brief

- **The Idea in One Line:** A woven geometric shopping basket (`Kesta`) formed by three horizontal receipt barcode bars that fold upward into a checkmark—symbolizing a verified grocery basket and a balanced tax ledger.
- **Mark Type:** Symbol + Wordmark (`Kesta` set in bold geometric sans `Plus Jakarta Sans 700` with a custom angled leg on the `K`; the standalone basket-checkmark symbol works solo for app icons and favicons).
- **Small-Scale & Large-Scale Requirements:**
  - Must read cleanly at **16×16 px** (favicon) using only 3 bold strokes (`2.5px` stroke weight at 16px grid) with zero thin hairlines.
  - Must scale to a **1024×1024 px** iOS/Android App Store icon on a solid Deep Forest Slate (`#0F1210`) squircle background with an Emerald-to-Mint (`#0B8457` -> `#38E29D`) symbol and **no alpha transparency**.
- **Required Deliverables:**
  1. Master vector mark (`logo-mark.svg` and `logo-full.svg`).
  2. App Store / Google Play icon (`icon-1024.png`, `1024×1024`, opaque `#0F1210` background).
  3. Favicon set (`favicon.ico`, `favicon-16x16.png`, `favicon-32x32.png`, `apple-touch-icon-180x180.png`).
  4. OpenGraph social preview card (`og-1200x630.png`, showing the Kesta mark, tagline, and 30-free-scans badge).
- **Anti-Similarity Rule (Strict Clean-Room Check):**
  - The original app uses a blue/indigo tilted paper ticket icon with a zigzag bottom edge. **Kesta's mark must NOT use a tilted paper rectangle, zigzag receipt teeth, or blue/indigo gradients.** Place the original's icon beside every draft to verify zero shared geometry or colour pair.

---

## 4. Brand Voice & 10 Rewritten Core Strings

### Three Voice Pillars
1. **Clear, not clinical** — We speak in plain everyday Spanish/English (`"Tu cesta bajo control"`, `"Precio por kg"`), never cold ERP jargon.
2. **Fair, not pushy** — We state our **30 free AI scans/month** upfront and never trick users with hidden 1-ticket paywalls.
3. **Grounded, not hyped** — Instead of vague "AI magic" claims, we name the concrete job: reading line items, sorting by true purchase date, comparing supermarkets, and exporting IVA spreadsheets.

### Five Do & Don't Pairs
| Do (Kesta Voice) | Don't (Original / Generic SaaS Echoes) |
| :--- | :--- |
| **Do** state exact numbers upfront: *"tienes 30 lecturas IA gratis cada mes"*. | **Don't** say *"Gratis"* in the headline and block the user after 1 ticket. |
| **Do** refer to household & freelance reality: *"supermercados"*, *"tu cesta"*, *"libro CSV con IVA"*. | **Don't** use generic corporate buzzwords like *"optimiza tus sinergias financieras"*. |
| **Do** confirm data ownership: *"tanto en la nube como en este teléfono. No queda rastro."* | **Don't** use vague deletion warnings or hide the account deletion button. |
| **Do** highlight date accuracy: *"Leyendo productos, fecha de compra e IVA..."*. | **Don't** index receipts by scan timestamp or omit thousands separators (`1.234,56 €`). |
| **Do** guide action in one verb: *"Toca cualquier producto para comparar su precio entre supermercados"*. | **Don't** write passive instructions (*"Seleccione un artículo para consultar..."*). |

### The 10 Most-Seen Strings Rewritten in Kesta's Voice
All 10 strings have been updated live in `lib/features/tickets/presentation/screens/`:

| # | Screen / Context | Old / Placeholder String | New Kesta Voice String |
| :- | :--- | :--- | :--- |
| **1** | `S01` Auth Hero Subtitle | *Digitaliza tus recibos y analiza tus compras con IA.* | **Tu cesta bajo control: 30 escaneos IA gratis al mes, precios por tienda e IVA al instante.** |
| **2** | `S02` Empty State Title | *Sin tickets registrados* | **Tu cesta está vacía** |
| **3** | `S02` Empty State Body | *Pulsa el botón central del escáner para digitalizar tu primera compra.* | **Escanea tu primer ticket con el botón central (tienes 30 lecturas IA gratis cada mes).** |
| **4** | `S03` Scanner Framing Hint | *Encuadra el ticket dentro del marco azul* | **Encuadra el ticket dentro del visor esmeralda** |
| **5** | `S03` AI Extraction Progress | *Extrayendo líneas e IVA con IA...* | **Leyendo productos, fecha de compra e IVA...** |
| **6** | `S04` Review Confirm Tooltip | *Guardar ticket verificado* | **Confirmar y guardar en Kesta** |
| **7** | `S05` Ticket Detail Subtitle | *Selecciona un artículo para consultar su evolución de precios* | **Toca cualquier producto para comparar su precio entre supermercados** |
| **8** | `S10` Accountant CSV CTA | *Exportar gastos a CSV* | **Descargar libro CSV con IVA** |
| **9** | `S10` GDPR Delete Dialog | *Se borrarán tu perfil y todos tus tickets en la nube y en el dispositivo. Esta acción no se puede deshacer.* | **Borraremos de inmediato tu cuenta y todos tus tickets tanto en la nube como en este teléfono. No queda rastro.** |
| **10** | `main.dart` App Title | *SmartTickets* | **Kesta** |

---

## 5. Clean Sweep Verification (`sweep.py`)

Configured in [`replica/brand.json`](./brand.json) to block any occurrence of `"Smart Tickets"`, `"SmartTickets"`, `"lghdeveloper"`, `"com.lghdeveloper.ticketsapp"`, `"smartticketsapp.com"`, `"lghdeveloper.com"`, or any of the original palette hex codes (`#4F67F0`, `#6344F5`, `#7892FF`, `#111113`, `#1D1D20`, `#26262B`, `#2E2E36`):

```bash
python C:\Users\javir\.gemini\config\skills\replica-brand\sweep.py output/SmartTickets --config output/SmartTickets/replica/brand.json
```

**Result:** `Clean. Nothing of the original's name, domain or colours found.` (`Exit code 0`).
