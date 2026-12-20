# Especificación de Requisitos — Actualizaciones In-App (GitHub Releases) y Keystore de Release

- **Proyecto:** Kesta (`output/SmartTickets/`)
- **Complejidad:** `COMPLEX`

---

## 1. Requisitos Funcionales (Notación EARS)

### R1 — Detección de Nueva Versión
- **R1.1 (Evento):** CUANDO el usuario entre a la pantalla principal (`S02`) en una plataforma móvil (no Web), el sistema DEBERÁ consultar en segundo plano `https://api.github.com/repos/JavierRodrBrv/Kesta/releases/latest` una vez por sesión (timeout máximo 5 s), sin bloquear la UI ni mostrar errores si el dispositivo está offline.
- **R1.2 (Ubicuo):** El sistema DEBERÁ comparar la versión instalada (`package_info_plus`) contra `tag_name` usando comparación semántica (`MAJOR.MINOR.PATCH`), ignorando prefijos `v` y sufijos `+build`.
- **R1.3 (Estado):** MIENTRAS la versión remota ya haya sido pospuesta por el usuario en las últimas 24 horas y no esté marcada como obligatoria (`[FORCE]`), el sistema NO DEBERÁ volver a mostrar el modal automáticamente.

### R2 — Modal de Actualización, Descarga In-App e Instalación Android
- **R2.1 (Evento):** CUANDO exista una versión más reciente disponible, el sistema DEBERÁ mostrar un modal con el Design System de Kesta indicando versión actual → nueva, notas de la release y tamaño del APK (si está disponible).
- **R2.2 (Evento):** CUANDO el usuario pulse **"Actualizar"** en Android y exista `apkDownloadUrl`, el sistema DEBERÁ descargar el APK en streaming al directorio temporal mostrando progreso real (`%` y MB) en el modal y lanzar automáticamente el instalador nativo de Android mediante `FileProvider` + `MethodChannel`.
- **R2.3 (Evento):** SI la descarga o el instalador fallan (o la plataforma es iOS), el sistema DEBERÁ ofrecer un botón de respaldo **"Abrir en GitHub"** que abra `releasePageUrl` en el navegador externo.
- **R2.4 (Evento):** CUANDO el usuario pulse **"Buscar actualizaciones"** en `S10` (Ajustes), el sistema DEBERÁ forzar la comprobación ignorando el cooldown y mostrar el modal si hay actualización o un SnackBar informativo si ya tiene la última versión.

### R3 — Firma Estable de Release (Keystore Android + CI/CD)
- **R3.1 (Ubicuo):** `android/app/build.gradle.kts` DEBERÁ cargar `android/key.properties` si existe para firmar `release` con el keystore propio, manteniendo fallback a `debug` en desarrollo local cuando `key.properties` no exista.
- **R3.2 (Invariante):** Ningún archivo `key.properties`, `*.jks` ni `*.keystore` DEBERÁ poder versionarse en Git (protegido en `.gitignore`).
- **R3.3 (Evento):** CUANDO se ejecute `.github/workflows/release_android.yml` y existan los secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` y `ANDROID_KEY_PASSWORD`, el pipeline DEBERÁ reconstruir el keystore y `android/key.properties` antes de `flutter build apk --release` y limpiarlos al terminar.

---

## 2. Criterios de Aceptación (Binarios)
- [ ] **AC-01:** `CompareSemVerUseCase` compara correctamente `1.1.0 < 1.2.0`, `1.2.0 < 1.10.0`, `v1.1.0 == 1.1.0+2`, `2.0.0 > 1.9.9`.
- [ ] **AC-02:** `GithubAppUpdateRepository` parsea correctamente el JSON de `/releases/latest`, extrae el asset `.apk`, detecta `[FORCE]` y gestiona el cooldown de 24 h en `SharedPreferences`.
- [ ] **AC-03:** `AndroidManifest.xml`, `file_paths.xml` y `MainActivity.kt` exponen `MethodChannel('com.kestaapp.kesta_app/updater')` (`installApk`) usando `FileProvider` y `REQUEST_INSTALL_PACKAGES`.
- [ ] **AC-04:** `AppUpdateDialog` renderiza versión, novedades, barra de progreso en descarga, estado de error con fallback a GitHub y botones traducidos ES/EN.
- [ ] **AC-05:** `S10` (Ajustes) incluye acción manual "Buscar actualizaciones" y `S02` (Inicio) realiza el chequeo silencioso una vez por sesión.
- [ ] **AC-06:** `build.gradle.kts` y `release_android.yml` soportan firma estable con keystore vía `key.properties` / GitHub Secrets.
- [ ] **AC-07:** `dart analyze` = 0 warnings/errores y `flutter test` = 100 % verde.
