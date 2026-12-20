# Plan de Tareas — Actualizaciones In-App y Keystore

- [x] **Domain (`CORE_AGENT`):** `AppUpdateInfo`, `CompareSemVerUseCase`, `AppUpdateRepository`.
- [x] **Data (`DATA_AGENT`):** `GithubAppUpdateRepository` (API GitHub Releases, descarga streaming con progreso, cooldown 24h, `MethodChannel`).
- [x] **Android Nativo & CI/CD (`DEVOPS_AGENT`):** `AndroidManifest.xml`, `file_paths.xml`, `MainActivity.kt`, `build.gradle.kts`, `.gitignore`, `release_android.yml`.
- [x] **Presentation (`PRESENTATION_AGENT`):** `app_es.arb`/`app_en.arb`, `AppUpdateDialog`, integración en `S02` (auto 1x/sesión) y `S10` (botón manual).
- [x] **QA (`QA_AGENT`):** `test/app_update_test.dart`, `dart analyze` (0 issues), `flutter test` (69/69 verde).
