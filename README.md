<p align="center">
  <img src="assets/icon/kesta_icon.png" width="110" alt="Kesta logo" />
</p>

<h1 align="center">Kesta — AI Receipt Scanner & Price Tracker</h1>

<p align="center">
  <strong>Aplicación multiplataforma en Flutter para digitalizar tickets con IA, analizar gastos por categoría, comparar evolución de precios entre supermercados y exportar IVA en CSV.</strong>
</p>

<p align="center">
  <a href="https://javierrodrbrv.github.io/Kesta/">
    <img src="https://img.shields.io/badge/Demo%20Web-Probar%20en%20vivo-0B8457?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Probar Demo Web" />
  </a>
  <a href="https://github.com/JavierRodrBrv/Kesta/releases/latest">
    <img src="https://img.shields.io/badge/Android%20APK-Descargar%20Release-3DDC84?style=for-the-badge&logo=android&logoColor=black" alt="Descargar APK Android" />
  </a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.10+-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Architecture-Clean%20%2B%20BLoC-6C63FF" alt="Clean Architecture + BLoC" />
  <img src="https://img.shields.io/badge/Backend-Supabase%20%2B%20Gemini%20AI-3ECF8E?logo=supabase&logoColor=white" alt="Supabase + Gemini AI" />
  <img src="https://img.shields.io/badge/Tests-47%20Passing-brightgreen" alt="47 Tests Passing" />
  <img src="https://img.shields.io/badge/i18n-ES%20%7C%20EN-orange" alt="i18n ES EN" />
</p>

---

## Demo en vivo (sin registro)

* **Web App (GitHub Pages):** **[https://javierrodrbrv.github.io/Kesta/](https://javierrodrbrv.github.io/Kesta/)**  
  Arranca directamente en modo demo interactivo con tickets reales de ejemplo, analíticas, histórico de precios, presupuestos, cambio de idioma (ES/EN) y tema claro/oscuro.
* **Android (APK Release):** **[Descargar última versión en GitHub Releases](https://github.com/JavierRodrBrv/Kesta/releases/latest)**

---

## Capturas reales de la aplicación

| Inicio de Sesión (OAuth) | Inicio y Resumen | Ticket Real + Extracción IA |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_login.png" width="220" alt="Login Google y Email" /> | <img src="docs/screenshots/02_home.png" width="220" alt="Inicio y tickets" /> | <img src="docs/screenshots/03_ticket_detail.png" width="220" alt="Detalle de ticket escaneado con IA" /> |

| Analíticas de Gasto | Comparador de Precios | Ajustes y Exportación CSV |
| :---: | :---: | :---: |
| <img src="docs/screenshots/04_analytics.png" width="220" alt="Analíticas de gasto" /> | <img src="docs/screenshots/08_price_history.png" width="220" alt="Comparador de precios" /> | <img src="docs/screenshots/07_settings_bottom.png" width="220" alt="Exportación contable CSV y versión" /> |

---

## Funcionalidades clave

* **Escaneo de tickets con IA multimodal:** Extracción estructurada de comercio, fecha, líneas de producto, cantidades/peso, precios unitarios y desglose de IVA mediante **Supabase Edge Functions + Gemini AI** con **caché SHA-256** para evitar reprocesamientos y reducir costes de inferencia.
* **Captura nativa multiplataforma:** Escáner de documentos con **Google ML Kit** en Android, fallback automático a cámara/galería en iOS e importación de imágenes y PDFs (`file_picker` / `image_picker`).
* **Histórico de precios y comparador:** Seguimiento automático de la evolución de precio de cada producto normalizado entre comercios, con alertas de subida.
* **Control de presupuestos y analíticas:** Gráficas por categoría y periodo, alertas por umbral de gasto y exportación contable en **CSV** con soporte nativo de Share Sheet (`share_plus`, incluido `sharePositionOrigin` en iPad).
* **Autenticación y sincronización multi-dispositivo:** Supabase Auth (Email + OTP / Deep Links de recuperación, **Google Sign-In** y **Sign in with Apple** en iOS con `nonce` SHA-256) y borrado completo de cuenta (cumplimiento App Store Guideline 5.1.1(v)).
* **Offline-first & UX pulida:** Detección de conectividad en tiempo real (`connectivity_plus`), caché local persistente (`shared_preferences`), localización completa **ES/EN** (`intl` / `.arb`), tema claro/oscuro animado y Design System basado en tokens (WCAG AA/AAA).

---

## Arquitectura y Stack Técnico

El proyecto sigue **Clean Architecture** con separación estricta por capas y gestión de estado unidireccional:

```text
lib/
├── app/router/                 # Navegación declarativa (go_router) y transiciones custom
├── core/
│   ├── error/                  # Failures tipados y ErrorMapper centralizado
│   ├── localization/           # Localización de errores y extensiones l10n (ES/EN)
│   ├── network/                # Servicio reactivo de conectividad
│   ├── theme/                  # Design tokens, paleta WCAG y categorías
│   └── widgets/                # Primitivas UI, animaciones y loaders propios
├── features/tickets/
│   ├── domain/                 # Entidades inmutables (Equatable) y contrato TicketRepository
│   ├── data/                   # Repositorios (Supabase REST + caché local persistente)
│   └── presentation/           # TicketsCubit (BLoC), 11 pantallas y modales
└── l10n/                       # Recursos ARB generados (app_es.arb / app_en.arb)
```

| Capa / Área | Tecnología |
| :--- | :--- |
| **Framework** | Flutter 3 & Dart 3 (Android, iOS, Web) |
| **Estado y DI** | `flutter_bloc` (Cubit), `equatable`, `get_it` |
| **Errores funcionales** | `fpdart` (`Either<Failure, T>`) |
| **Navegación** | `go_router` con soporte de Deep Links |
| **Backend & IA** | Supabase (Auth, REST, Storage, Edge Functions) + Gemini Vision |
| **CI/CD** | GitHub Actions → despliegue automático de la demo Web en GitHub Pages |
| **Testing** | `flutter_test`, `bloc_test`, `mocktail` (**47 tests automatizados**, `dart analyze` con 0 issues) |

---

## Ejecución en local

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Ejecutar análisis estático y batería de tests (47 tests)
dart analyze
flutter test

# 3. Lanzar en modo demo Web
flutter run -d chrome

# 4. Compilar release Web o Android
flutter build web --release
flutter build apk --release
```

---

## Autor y Contacto

Desarrollado por **Javier Rodríguez** — *Flutter & Mobile Developer*.

* **GitHub:** [github.com/JavierRodrBrv](https://github.com/JavierRodrBrv)
* **Demo interactiva:** [javierrodrbrv.github.io/Kesta](https://javierrodrbrv.github.io/Kesta/)
