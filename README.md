# 🧾 Kesta — AI Receipt Scanner & Expense Manager

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Backend-Supabase-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![Google Gemini](https://img.shields.io/badge/AI-Google%20Gemini-4285F4?logo=google&logoColor=white)](https://ai.google.dev)
[![Architecture](https://img.shields.io/badge/Architecture-Clean%20%2B%20BLoC%20(AMG%20v2.4)-blueviolet)](#architecture)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

**Kesta** is an intelligent, privacy-first mobile application built with **Flutter** that scans, extracts, and manages expense receipts with near-instant speed. Powered by a high-availability **Google Gemini AI cascade** and **Supabase Backend**, it transforms paper and digital receipts into structured financial insights with zero manual typing.

---

## ✨ Features

- 📸 **AI Receipt Extraction:** Point the camera at any supermarket or restaurant ticket. Gemini extracts merchant, date, tax breakdown, individual product lines, and totals in seconds.
- ⚡ **High-Availability AI Cascade:** Resilient multi-tier fallback (`gemini-flash-lite-latest` → `gemini-3.5-flash` → `gemini-3.5-flash-lite`) designed for Google Free Tier reliability.
- 🔒 **SHA-256 Deduplication Cache:** Exact duplicate scans return instantly from cryptographic cache at $0 token cost.
- 🛡️ **Privacy-First:** User personal data (email, name, user_id) is never sent to AI providers.
- 📊 **Budgets & Analytics:** Track spending across categories (Supermarket, Restaurant, Fuel, Shopping, Health, Services) with progress meters and period comparisons.
- 📱 **Obsidian Carbon Design System:** Dark-mode UI (`#111113`), Electric Indigo accents (`#4F67F0`), tabular figures, WCAG AA/AAA contrast, and 120 FPS sliver lists.
- 💾 **Offline-First:** Works offline with local SQLite storage; automatically syncs with Supabase when online.
- 🔍 **Interactive Viewer:** Pinch-to-zoom and pan on captured receipt photos.

---

## 🏗️ Architecture

Kesta strictly follows **Clean Architecture** and the **AMG v2.4 (Architect Master Governor)** standard:

```text
lib/
├── core/
│   ├── failures/           # Typed domain failures (NetworkFailure, ServerFailure...)
│   ├── network/            # HttpClient, SSL & interceptors
│   ├── theme/              # AppColors, AppTokens (Obsidian Carbon Design System)
│   └── utils/              # Formatters (currency, dates)
└── features/
    └── tickets/
        ├── domain/         # Pure business models (ReceiptEntity, TicketRepository)
        ├── data/           # Remote & Local data sources (Supabase REST + SQLite)
        └── presentation/   # BLoC/Cubit, GoRouter, Slivers & Screens (S01 - S10)
supabase/
├── migrations/             # SQL schemas, RLS policies, RPC functions
└── functions/              # Deno Edge Functions (extract-receipt, export-expenses...)
```

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.10.0` or higher)
- [Dart SDK](https://dart.dev/get-dart)
- [Supabase CLI](https://supabase.com/docs/guides/cli) *(optional, for local Edge Functions)*

### 1. Clone the repository

```bash
git clone https://github.com/JavierRodrBrv/kesta.git
cd kesta
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Environment Configuration

Copy `.env.example` to `.env` (or pass values via `--dart-define`):

```bash
cp .env.example .env
```

Variables required:
- `SUPABASE_URL`: Your Supabase Project URL.
- `SUPABASE_ANON_KEY`: Your Supabase Anonymous Public Key.
- `GEMINI_API_KEY`: *(Optional in app)* Can be entered in the mobile UI under *Ajustes → Motor IA* or configured as a Supabase Edge Function secret.

### 4. Run the app

```bash
flutter run
```

---

## 🧪 Testing & Code Quality

Run tests and strict static analysis:

```bash
# Run unit & widget tests (26 test suite)
flutter test

# Run linter & static analysis
dart analyze
```

---

## 🔐 Security & RLS

All database tables (`receipts`, `receipt_items`, `budgets`, `profiles`) are protected with **PostgreSQL Row Level Security (RLS)**. Users can only read and mutate their own financial data.

---

## 📄 License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.
