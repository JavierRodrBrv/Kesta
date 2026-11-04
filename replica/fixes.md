# Replica Entrepreneur — What Users Hate, The Fix Plan & Positioning Angle

> **Sample Size Disclosure (Strict Honesty Rule):**
> - **Direct reviews of `Smart Tickets` (`id=6743416159`, `com.lghdeveloper.ticketsapp`):** **4 public written reviews** globally on the Apple App Store (`3` in Spain `es`, `1` in Mexico `mx`) and **0 public written reviews** on Google Play (`"Ratings and reviews are verified... hasn't received enough ratings or reviews to display a summary"`).
> - **Category & Peer Receipt-Scanner Reviews:** Because 4 direct reviews alone are a small sample (`< 30`), we supplemented the dataset with **42 verbatim, linked Apple App Store reviews** from competing iOS receipt scanners in the exact same category (`id=454155575`, `id=1550270774`, `id=1528787066`) and **28 verbatim, linked Hacker News comments** via the official Algolia API (`hn.algolia.com`) discussing receipt OCR, Expensify, and expense tracking.
> - **Total Verifiable Dataset in [`replica/reviews.csv`](./reviews.csv):** **74 verbatim, linked rows** across **3 distinct sources** (`app-store-smart-tickets`, `app-store-category-peers`, `hacker-news`), ranked by `reviews.py` into [`replica/feedback.md`](./feedback.md).

---

## 1. Three Ranked Lists

### A. What They Hate (Complaints about things the app & category peers do)

1. **Aggressive Paywalls & 1-Ticket/Month Free Tier Trap** — **16 reviews across 3 sources** (Score `9.3`, avg rating `2.0★`)
   - *The problem:* `Smart Tickets` markets itself as a free AI receipt scanner, but users hit a hard paywall after scanning **just 1 ticket per month** with AI, forcing tedious manual entry or an immediate subscription.
   - *Verbatim quotes:*
     - `"Mentida. Diuen que es gratuïta però sols pot entrar 1 TICKET AL MES. No pots fer res"` (`app-store-smart-tickets`, `1★`) — https://apps.apple.com/es/app/id6743416159
     - `"Subscription based garbage."` (`app-store-category-peers`, `1★`) — https://apps.apple.com/us/app/id1550270774
     - `"Requiring subscription."` (`app-store-category-peers`, `1★`) — https://apps.apple.com/us/app/id1528787066

2. **Purchase Date vs. Scan Date Mismatch, Missing Thousands Separators & Spanish OCR Failures** — **16 reviews across 3 sources** (Score `6.4`, avg rating `1.8★`)
   - *The problem:* In `Smart Tickets`, scanned tickets fail to index by their actual printed **purchase date (`fecha de compra`)** when browsing the calendar, and currency figures lack **thousands separators (`separación de miles`)**. Across category peers, multi-receipt scans crash and Spanish receipts fail recognition.
   - *Verbatim quotes:*
     - `"Fechas y moneda. Los tickets no se guardan con la fecha de compra en la aplicación cuando quieres ver en el calendario. Y la moneda no hace la separación de miles"` (`app-store-smart-tickets`, `3★`) — https://apps.apple.com/mx/app/id6743416159
     - `"Very poor experience with no recognition of info in spanish."` (`app-store-category-peers`, `1★`) — https://apps.apple.com/es/app/id1550270774
     - `"App crashes every time I use scan multiple receipts function."` (`app-store-category-peers`, `1★`) — https://apps.apple.com/us/app/id1550270774

3. **Disappearing Receipts & Silent Cloud/Local Data Loss** — **8 reviews across 2 sources** (Score `5.2`, avg rating `1.0★`)
   - *The problem:* Users accumulate months of receipts for tax season or budgeting only to have local storage wipe them after an OS update or app freeze during report generation.
   - *Verbatim quotes:*
     - `"Me borró TODOS los tickets. Usando iPhone 15 Pro MAX. De un dia a otro perdió todos los tickets. Un desastre."` (`app-store-category-peers`, `1★`) — https://apps.apple.com/es/app/id454155575
     - `"Receipts Randomly Disappeared. All my tickets that I’ve accumulated this past year disappeared. What’s the point of having this app if they just erase it?"` (`app-store-category-peers`, `1★`) — https://apps.apple.com/us/app/id454155575

4. **Manual Entry Friction When Quota Is Exhausted or Offline** — **7 reviews across 3 sources** (Score `2.8`, avg rating `3.8★`)
   - *The problem:* Users who refuse to pay or who scan offline are forced to type every single product line by hand.
   - *Verbatim quotes:*
     - `"Muy útil. Se puede usar completamente gratis si introduces los tickets manualmente. Va bien 👌🏼"` (`app-store-smart-tickets`, `5★`) — https://apps.apple.com/es/app/id6743416159
     - `"I still have to manually add up."` (`app-store-category-peers`, `1★`) — https://apps.apple.com/us/app/id1550270774

5. **Privacy Concerns Around Cloud Receipt Uploads & Third-Party Human Transcription *(thin — 1 source)*** — **5 comments across 1 source** (Score `1.8`)
   - *The problem:* Technical users distrust apps that silently upload full financial receipts to opaque cloud buckets or third-party human annotators.
   - *Verbatim quotes:*
     - `"Also reminds me of the revelation that Expensify was mostly using manual transcription vs."` (`hacker-news`) — https://news.ycombinator.com/item?id=39935600

---

### B. What Is Missing (Features people ask for by name)

1. **Purchase-Date Calendar Indexing, Thousands Separator Formatting & Sticky Search Filters** — **6 reviews across 2 sources** (Score `2.2`, avg rating `4.0★`)
   - *The request:* Keep receipts strictly ordered and filterable by `purchase_date` (not scan timestamp), format all currencies with proper thousands separators (`1.234,56 €`), and preserve active filter state when inspecting a ticket detail and returning to search (`S06 -> S05 -> S06`).
   - *Verbatim quotes:*
     - `"Los tickets no se guardan con la fecha de compra en la aplicación cuando quieres ver en el calendario. Y la moneda no hace la separación de miles"` (`app-store-smart-tickets`, `3★`) — https://apps.apple.com/mx/app/id6743416159
     - `"However, its inability to remember filters, page numbers, and sorts after looking at detailed information, makes it much more difficult than it needs to be."` (`app-store-category-peers`, `3★`) — https://apps.apple.com/us/app/id1528787066

2. **Accountant-Ready CSV/Spreadsheet Export with Tax/IVA Breakdown & Cloud Drive Portability** — **6 reviews across 2 sources** (Score `2.1`, avg rating `3.7★`)
   - *The request:* Instant one-tap CSV/Excel export with separated Net (`Base Imponible`), VAT (`IVA %`), and Gross (`Total`) columns so users never get locked into a proprietary database.
   - *Verbatim quotes:*
     - `"Export documents."` (`app-store-category-peers`, `1★`) — https://apps.apple.com/us/app/id454155575
     - `"And if at all possible consider Google Drive integration?"` (`hacker-news`) — https://news.ycombinator.com/item?id=7981624

3. **Offline-First Local Persistence + Zero-Data-Loss Sync *(thin — 1 source in requests, reinforced by 8 data-loss complaints)*** — **3 reviews** (Score `1.2`)
   - *The request:* Instant local access and export even without internet connectivity.

---

### C. What Is Unsolved (Whole jobs or groups the original ignores)

1. **Spanish & LATAM Freelancers (*Autónomos*) Who Need Quarterly IVA Deduction Ready for Their *Gestoría***
   - *Why it is unsolved:* Consumer supermarket trackers only store the final receipt total (`total_cents`), whereas corporate tools like Expensify charge per-seat enterprise fees and are bloated for a solo *autónomo*. Solo freelancers need supermarket price comparison **and** automatic multi-rate Spanish IVA extraction (`4%`, `10%`, `21%`) in a single lightweight app.
2. **Household Shoppers Who Scan 4–8 Supermarket Receipts a Week and Refuse a 1-Scan/Month Paywall**
   - *Why it is unsolved:* Nobody goes to the supermarket once a month. A 1-ticket/month free tier makes the app useless during the first week of testing (`"sols pot entrar 1 TICKET AL MES. No pots fer res"`). Offering **30 free AI scans per month** covers a full household's weekly grocery trips for free while monetizing power users and *autónomos*.

---

## 2. The Fix Plan (Top 6 Fixes by Evidence × Ease of Implementation)

All 6 fixes below have been added to [`replica/features.csv`](./features.csv) with `original=no, clone=yes`:

| # | Fix to Build / Change | Size | Responsible Skill | Status in Clone | Evidence |
| :- | :--- | :-: | :--- | :---: | :--- |
| **F1** | **Generous 30 Free AI Scans/Month Quota (30x the original's 1-ticket limit) + Transparent Quota Counter** | `S` | `/replica-backend` & `/replica-launch` | **Done** (`extract-receipt/index.ts` enforces `30` free scans/month instead of `1`) | Theme #1 (`16` reviews, `3` sources; `1★` review on `Smart Tickets`: *"sols pot entrar 1 TICKET AL MES"*) |
| **F2** | **Thousands Separator Currency Formatting (`1.234,56 €`) Across All Screens & Exports** | `S` | `/replica-build` | **Done** (`formatCents` in `ticket_entities.dart` formats thousands with `.` and decimals with `,`) | Theme #2 (`16` reviews, `3` sources; `3★` review on `Smart Tickets`: *"Y la moneda no hace la separación de miles"*) |
| **F3** | **Strict Purchase-Date (`purchase_date`) Indexing & Chronological Sorting Instead of Scan Timestamp** | `S` | `/replica-build` & `/replica-backend` | **Done** (`idx_receipts_user_date` in `schema.sql` & `TicketsCubit` sort by `purchaseDate` descending) | Theme #2 (`3★` review on `Smart Tickets`: *"Los tickets no se guardan con la fecha de compra en la aplicación cuando quieres ver en el calendario"*) |
| **F4** | **Sticky Search Query & Category Filter State Across Detail Navigation (`S06 -> S05 -> S06`)** | `S` | `/replica-build` | **Done** (`TicketsCubit` persists `searchQuery` and `selectedCategory` in state when navigating to `S05` and back) | Request #1 (`3★` App Store review: *"inability to remember filters, page numbers, and sorts after looking at detailed information"*) |
| **F5** | **Spanish Multi-Rate IVA Breakdown (`4%`, `10%`, `21%`) + UTF-8 BOM Accountant CSV Export** | `M` | `/replica-build` & `/replica-backend` | **Done** (`TaxBreakdownLine` entity, `S03` breakdown card, and `export-expenses` Edge Function with `base_imponible_eur` + `iva_eur`) | Request #2 (`6` reviews across `2` sources + Unsolved Job #1 for Spanish *autónomos*) |
| **F6** | **Offline-First Local Cache + Transactional RPC Save (`save_verified_receipt`) to Prevent Data Loss** | `M` | `/replica-build` & `/replica-backend` | **Done** (`LocalMemoryTicketRepository` + atomic PostgreSQL RPC `save_verified_receipt` + instant local CSV backup in `S10`) | Hate #3 (`8` reviews across `2` sources on lost/erased tickets: *"Me borró TODOS los tickets"*) |

---

## 3. The Positioning Angle

### Option 1 — The Fair-Quota Household & Freelancer Angle *(RECOMMENDED)*
> **For** Spanish and LATAM households and *autónomos* **who** hate downloading a "free" AI receipt scanner only to hit a 1-ticket-per-month paywall, misordered scan dates, and missing tax breakdowns,
> **our app** gives you **30 free AI scans every month**, indexes every receipt by its true purchase date with proper currency formatting (`1.234,56 €`), tracks supermarket price drops item by item, and exports accountant-ready IVA spreadsheets in one tap.
> *Evidence:* Theme #1 (`Price and paywalls`, 16 reviews across 3 sources) + Theme #2 (`Purchase date & currency formatting`, 16 reviews across 3 sources) + Request #2 (`CSV & tax export`, 6 reviews across 2 sources).

### Option 2 — The Price-Inflation Watchdog Angle
> **For** everyday supermarket shoppers **who** hate手动 typing line items just to see which store raised prices on olive oil, milk, or eggs,
> **our app** scans the entire paper ticket in 3 seconds, normalizes product names across Mercadona, Carrefour, Lidl, and Consum, and alerts you when your staples drop in price.
> *Evidence:* Theme #4 (`Manual entry friction`, 7 reviews across 3 sources) + Theme #1 (`16` reviews).

### Option 3 — The Zero-Data-Loss Tax & Expense Vault Angle
> **For** self-employed professionals **who** hate losing months of scanned receipts to buggy local storage or paying bloated per-seat fees for enterprise expense tools,
> **our app** combines atomic cloud-synced receipt storage with instant UTF-8 Excel/CSV exports broken down by net base and IVA rate.
> *Evidence:* Hate #3 (`Disappearing receipts`, 8 reviews across 2 sources) + Request #2 (`Integrations & export`, 6 reviews across 2 sources).

---

### Recommended Angle for `/replica-brand` and `/replica-launch`
We recommend **Option 1 (The Fair-Quota Household & Freelancer Angle)**. It directly neutralizes the #1 `1★` complaint against `Smart Tickets` (*"sols pot entrar 1 TICKET AL MES"*) and the #2 `3★` complaint (*"fecha de compra... separación de miles"*), while expanding the addressable market to both families (supermarket price comparison) and *autónomos* (one-tap IVA CSV export).
