# Diseño Técnico — Actualizaciones In-App y Keystore de Release

## 1. Flujo de Datos

```mermaid
flowchart TD
    S02["S02 HomeScreen (auto 1x/sesión)"] --> Repo["AppUpdateRepository"]
    S10["S10 SettingsScreen (botón manual)"] --> Repo
    Repo --> GH["GitHub API /releases/latest"]
    Repo --> SemVer["CompareSemVerUseCase (Domain)"]
    Repo --> Prefs["SharedPreferences (cooldown 24h)"]
    S02 --> Modal["AppUpdateDialog"]
    S10 --> Modal
    Modal -->|"Actualizar (Android)"| Download["HttpClient streaming -> temp/kesta_update.apk"]
    Download --> Channel["MethodChannel com.kestaapp.kesta_app/updater"]
    Channel --> Native["MainActivity.kt + FileProvider -> Android Installer"]
    Modal -->|"Fallback / iOS"| Browser["url_launcher -> GitHub Releases"]
```

## 2. Capas Clean Architecture (`lib/features/updates/`)
- **`domain/entities/app_update_info.dart`:** `AppUpdateInfo` (`currentVersion`, `latestVersion`, `releaseNotes`, `apkDownloadUrl`, `releasePageUrl`, `apkSizeBytes`, `isMandatory`).
- **`domain/usecases/compare_semver_usecase.dart`:** `CompareSemVerUseCase` (`isNewer(String current, String latest)` y `compare(String a, String b)` en Dart puro, `<= 10 líneas` por método).
- **`domain/repositories/app_update_repository.dart`:** `AppUpdateRepository` (`checkForUpdate`, `downloadUpdateApk`, `installDownloadedApk`, `dismissVersion`).
- **`data/repositories/github_app_update_repository.dart`:** implementación contra `JavierRodrBrv/Kesta` usando `HttpClient`, `path_provider`, `package_info_plus`, `shared_preferences` y `MethodChannel`.
- **`presentation/widgets/app_update_dialog.dart`:** `AppUpdateDialog` + `showAppUpdateDialog(BuildContext, {required AppUpdateInfo info, required AppUpdateRepository repository})`.

## 3. Configuración Nativa Android & CI/CD
- `android/app/src/main/AndroidManifest.xml`: `REQUEST_INSTALL_PACKAGES` + `androidx.core.content.FileProvider` (`${applicationId}.fileprovider`).
- `android/app/src/main/res/xml/file_paths.xml`: `<cache-path name="apk_updates" path="." />`.
- `android/app/src/main/kotlin/.../MainActivity.kt`: `MethodChannel("com.kestaapp.kesta_app/updater")` (`installApk`).
- `android/app/build.gradle.kts` + `.github/workflows/release_android.yml`: firma condicional con `android/key.properties` (secrets de GitHub Actions) y fallback local seguro a `debug`.
