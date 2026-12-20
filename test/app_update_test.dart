import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:kesta_app/core/error/failures.dart';
import 'package:kesta_app/core/theme/app_theme.dart';
import 'package:kesta_app/features/updates/data/repositories/github_app_update_repository.dart';
import 'package:kesta_app/features/updates/domain/entities/app_update_info.dart';
import 'package:kesta_app/features/updates/domain/repositories/app_update_repository.dart';
import 'package:kesta_app/features/updates/domain/usecases/compare_semver_usecase.dart';
import 'package:kesta_app/features/updates/presentation/widgets/app_update_dialog.dart';
import 'package:kesta_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, Object> values = <String, Object>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    values[name] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse({required this.statusCode, required String body})
    : _bytes = utf8.encode(body);

  @override
  final int statusCode;

  final List<int> _bytes;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(<List<int>>[_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeHttpClientRequest implements HttpClientRequest {
  _FakeHttpClientRequest(this._response);

  final HttpClientResponse _response;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _response;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this._responseBuilder);

  final HttpClientResponse Function(Uri url) _responseBuilder;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakeHttpClientRequest(_responseBuilder(url));

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeAppUpdateRepository implements AppUpdateRepository {
  _FakeAppUpdateRepository({
    this.downloadResult = const Right<Failure, String>('/tmp/kesta_update.apk'),
    this.installResult = const Right<Failure, bool>(true),
  });

  final Either<Failure, String> downloadResult;
  final Either<Failure, bool> installResult;
  final List<String> dismissedVersions = <String>[];
  final List<String> installedPaths = <String>[];

  @override
  Future<Either<Failure, AppUpdateInfo?>> checkForUpdate({
    bool ignoreDismissed = false,
  }) async => const Right<Failure, AppUpdateInfo?>(null);

  @override
  Future<Either<Failure, String>> downloadUpdateApk({
    required String downloadUrl,
    required void Function(double progress, int receivedBytes, int totalBytes)
    onProgress,
  }) async {
    onProgress(0.5, 512 * 1024, 1024 * 1024);
    return downloadResult;
  }

  @override
  Future<Either<Failure, bool>> installDownloadedApk(String filePath) async {
    installedPaths.add(filePath);
    return installResult;
  }

  @override
  Future<void> dismissVersion(String version) async {
    dismissedVersions.add(version);
  }
}

Map<String, dynamic> _buildReleasePayload({
  required String tagName,
  String body = 'Mejoras de rendimiento y correcciones.',
  String htmlUrl = 'https://github.com/JavierRodrBrv/Kesta/releases/tag/v1.2.0',
  String apkUrl =
      'https://github.com/JavierRodrBrv/Kesta/releases/download/v1.2.0/kesta-v1.2.0.apk',
  int apkSize = 30828134,
}) {
  return <String, dynamic>{
    'tag_name': tagName,
    'body': body,
    'html_url': htmlUrl,
    'assets': <Map<String, dynamic>>[
      <String, dynamic>{
        'name': 'checksums.txt',
        'browser_download_url':
            'https://github.com/JavierRodrBrv/Kesta/releases/download/v1.2.0/checksums.txt',
        'size': 256,
      },
      <String, dynamic>{
        'name': 'kesta-v1.2.0.apk',
        'browser_download_url': apkUrl,
        'size': apkSize,
      },
    ],
  };
}

Widget _buildDialogHost({
  required AppUpdateInfo info,
  required AppUpdateRepository repository,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('es'),
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Builder(
        builder: (BuildContext context) {
          return Center(
            child: ElevatedButton(
              onPressed: () {
                showAppUpdateDialog(
                  context,
                  info: info,
                  repository: repository,
                );
              },
              child: const Text('Abrir modal'),
            ),
          );
        },
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('AC-01 — CompareSemVerUseCase', () {
    const CompareSemVerUseCase useCase = CompareSemVerUseCase();

    test('1.1.0 vs 1.2.0 -> newer', () {
      // Arrange & Act
      final bool result = useCase.isNewer(current: '1.1.0', latest: '1.2.0');

      // Assert
      expect(result, isTrue);
      expect(useCase.compare('1.2.0', '1.1.0'), 1);
    });

    test('1.2.0 vs 1.10.0 -> newer (numeric comparison, not lexicographical)', () {
      // Arrange & Act
      final bool result = useCase.isNewer(current: '1.2.0', latest: '1.10.0');

      // Assert
      expect(result, isTrue);
      expect(useCase.compare('1.10.0', '1.2.0'), 1);
    });

    test('v1.1.0 vs 1.1.0+2 -> equal (not newer)', () {
      // Arrange & Act
      final int comparison = useCase.compare('v1.1.0', '1.1.0+2');
      final bool newerForward = useCase.isNewer(
        current: 'v1.1.0',
        latest: '1.1.0+2',
      );
      final bool newerReverse = useCase.isNewer(
        current: '1.1.0+2',
        latest: 'v1.1.0',
      );

      // Assert
      expect(comparison, 0);
      expect(newerForward, isFalse);
      expect(newerReverse, isFalse);
    });

    test('1.9.9 vs 2.0.0 -> newer', () {
      // Arrange & Act
      final bool result = useCase.isNewer(current: '1.9.9', latest: '2.0.0');

      // Assert
      expect(result, isTrue);
      expect(useCase.compare('2.0.0', '1.9.9'), 1);
    });

    test('2.0.0 vs 1.9.9 -> not newer', () {
      // Arrange & Act
      final bool result = useCase.isNewer(current: '2.0.0', latest: '1.9.9');

      // Assert
      expect(result, isFalse);
      expect(useCase.compare('1.9.9', '2.0.0'), -1);
    });
  });

  group('AC-02 — GithubAppUpdateRepository', () {
    test(
      'parseReleaseJson parses tag_name, extracts .apk asset, cleans [FORCE] and marks isMandatory = true',
      () {
        // Arrange
        final Map<String, dynamic> payload = _buildReleasePayload(
          tagName: 'v1.2.0',
          body: '[FORCE] Actualización crítica de seguridad.\n- Mejoras en escáner',
          apkSize: 30828134,
        );

        // Act
        final AppUpdateInfo? info = GithubAppUpdateRepository.parseReleaseJson(
          payload,
          currentVersion: '1.1.0',
        );

        // Assert
        expect(info, isNotNull);
        expect(info!.currentVersion, '1.1.0');
        expect(info.latestVersion, '1.2.0');
        expect(
          info.apkDownloadUrl,
          'https://github.com/JavierRodrBrv/Kesta/releases/download/v1.2.0/kesta-v1.2.0.apk',
        );
        expect(info.apkSizeBytes, 30828134);
        expect(info.formattedApkSize, '29.4 MB');
        expect(info.isMandatory, isTrue);
        expect(info.releaseNotes, contains('Actualización crítica de seguridad.'));
        expect(info.releaseNotes, contains('• Mejoras en escáner'));
        expect(info.releaseNotes, isNot(contains('[FORCE]')));
      },
    );

    test(
      'parseReleaseJson strips GitHub Full Changelog lines and raw Markdown tokens',
      () {
        final Map<String, dynamic> payload = _buildReleasePayload(
          tagName: 'v1.2.1',
          body:
              "## What's Changed\n"
              '- **Gastos recurrentes** mejorados en `Estadísticas`\n'
              '**Full Changelog**: https://github.com/JavierRodrBrv/Kesta/compare/v1.2.0...v1.2.1',
        );

        final AppUpdateInfo? info = GithubAppUpdateRepository.parseReleaseJson(
          payload,
          currentVersion: '1.2.0',
        );

        expect(info, isNotNull);
        expect(
          info!.releaseNotes,
          '• Gastos recurrentes mejorados en Estadísticas',
        );
        expect(info.releaseNotes, isNot(contains('Full Changelog')));
        expect(info.releaseNotes, isNot(contains('**')));
      },
    );

    test(
      'parseReleaseJson returns null when remote version is equal or older than currentVersion',
      () {
        // Arrange
        final Map<String, dynamic> samePayload = _buildReleasePayload(
          tagName: 'v1.1.0',
        );
        final Map<String, dynamic> olderPayload = _buildReleasePayload(
          tagName: 'v1.0.9',
        );

        // Act
        final AppUpdateInfo? sameResult =
            GithubAppUpdateRepository.parseReleaseJson(
              samePayload,
              currentVersion: '1.1.0',
            );
        final AppUpdateInfo? olderResult =
            GithubAppUpdateRepository.parseReleaseJson(
              olderPayload,
              currentVersion: '1.1.0',
            );

        // Assert
        expect(sameResult, isNull);
        expect(olderResult, isNull);
      },
    );

    test(
      'dismissVersion enforces 24h cooldown in SharedPreferences and re-surfaces after expiry or ignoreDismissed',
      () async {
        // Arrange
        DateTime fakeNow = DateTime(2026, 6, 1, 10, 0, 0);
        String activeTag = 'v1.2.0';
        final _FakeHttpClient fakeClient = _FakeHttpClient((Uri _) {
          return _FakeHttpClientResponse(
            statusCode: HttpStatus.ok,
            body: jsonEncode(_buildReleasePayload(tagName: activeTag)),
          );
        });
        final GithubAppUpdateRepository repo = GithubAppUpdateRepository(
          httpClient: fakeClient,
          currentVersionProvider: () async => '1.1.0',
          nowProvider: () => fakeNow,
        );

        // Act — Initial check before dismissal
        final Either<Failure, AppUpdateInfo?> initialRes =
            await repo.checkForUpdate();

        // Assert — Update is returned
        expect(initialRes.isRight(), isTrue);
        expect(initialRes.getOrElse((_) => null)?.latestVersion, '1.2.0');

        // Act — Dismiss version 1.2.0 and re-check 12 hours later
        await repo.dismissVersion('1.2.0');
        fakeNow = fakeNow.add(const Duration(hours: 12));
        final Either<Failure, AppUpdateInfo?> withinCooldownRes =
            await repo.checkForUpdate();
        final Either<Failure, AppUpdateInfo?> forcedCheckRes =
            await repo.checkForUpdate(ignoreDismissed: true);

        // Assert — Suppressed during 24h cooldown unless ignoreDismissed is true
        expect(withinCooldownRes.isRight(), isTrue);
        expect(withinCooldownRes.getOrElse((_) => null), isNull);
        expect(forcedCheckRes.isRight(), isTrue);
        expect(forcedCheckRes.getOrElse((_) => null)?.latestVersion, '1.2.0');

        // Act — Advance past 24h cooldown
        fakeNow = fakeNow.add(const Duration(hours: 12, minutes: 1));
        final Either<Failure, AppUpdateInfo?> afterCooldownRes =
            await repo.checkForUpdate();

        // Assert — Update is returned again after 24h
        expect(afterCooldownRes.isRight(), isTrue);
        expect(afterCooldownRes.getOrElse((_) => null)?.latestVersion, '1.2.0');

        // Act — Dismiss 1.2.0 again, then release 1.3.0 within 1 hour
        await repo.dismissVersion('1.2.0');
        fakeNow = fakeNow.add(const Duration(hours: 1));
        activeTag = 'v1.3.0';
        final Either<Failure, AppUpdateInfo?> newerVersionRes =
            await repo.checkForUpdate();

        // Assert — Different newer version bypasses cooldown of 1.2.0
        expect(newerVersionRes.isRight(), isTrue);
        expect(newerVersionRes.getOrElse((_) => null)?.latestVersion, '1.3.0');
      },
    );
  });

  group('AC-04 — AppUpdateDialog widget tests', () {
    const AppUpdateInfo baseInfo = AppUpdateInfo(
      currentVersion: '1.1.0',
      latestVersion: '1.2.0',
      releaseNotes: '- Nuevo soporte de actualizaciones automáticas.',
      releasePageUrl:
          'https://github.com/JavierRodrBrv/Kesta/releases/tag/v1.2.0',
      apkDownloadUrl:
          'https://github.com/JavierRodrBrv/Kesta/releases/download/v1.2.0/kesta-v1.2.0.apk',
      apkSizeBytes: 30828134,
      isMandatory: false,
    );

    testWidgets(
      'renders title, v1.1.0 → v1.2.0 transition, release notes, APK size, and both action buttons',
      (WidgetTester tester) async {
        // Arrange
        final _FakeAppUpdateRepository repo = _FakeAppUpdateRepository();
        await tester.pumpWidget(_buildDialogHost(info: baseInfo, repository: repo));

        // Act
        await tester.tap(find.text('Abrir modal'));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('Nueva actualización disponible'), findsOneWidget);
        expect(find.text('v1.1.0 → v1.2.0'), findsOneWidget);
        expect(
          find.text('- Nuevo soporte de actualizaciones automáticas.'),
          findsOneWidget,
        );
        expect(find.text('29.4 MB'), findsOneWidget);
        expect(find.text('Actualizar ahora'), findsOneWidget);
        expect(find.text('Más tarde'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'hides "Más tarde" button when isMandatory is true',
      (WidgetTester tester) async {
        // Arrange
        final _FakeAppUpdateRepository repo = _FakeAppUpdateRepository();
        final AppUpdateInfo mandatoryInfo = baseInfo.copyWith(isMandatory: true);
        await tester.pumpWidget(
          _buildDialogHost(info: mandatoryInfo, repository: repo),
        );

        // Act
        await tester.tap(find.text('Abrir modal'));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('Actualizar ahora'), findsOneWidget);
        expect(find.text('Más tarde'), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'tapping "Más tarde" invokes dismissVersion("1.2.0") and closes the modal',
      (WidgetTester tester) async {
        // Arrange
        final _FakeAppUpdateRepository repo = _FakeAppUpdateRepository();
        await tester.pumpWidget(_buildDialogHost(info: baseInfo, repository: repo));
        await tester.tap(find.text('Abrir modal'));
        await tester.pumpAndSettle();
        expect(find.byType(AppUpdateDialog), findsOneWidget);

        // Act
        await tester.tap(find.text('Más tarde'));
        await tester.pumpAndSettle();

        // Assert
        expect(repo.dismissedVersions, <String>['1.2.0']);
        expect(find.byType(AppUpdateDialog), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'shows error message and "Abrir en GitHub" fallback button when downloadUpdateApk fails',
      (WidgetTester tester) async {
        // Arrange
        final _FakeAppUpdateRepository repo = _FakeAppUpdateRepository(
          downloadResult: const Left<Failure, String>(
            NetworkFailure('Sin conexión'),
          ),
        );
        await tester.pumpWidget(_buildDialogHost(info: baseInfo, repository: repo));
        await tester.tap(find.text('Abrir modal'));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.text('Actualizar ahora'));
        await tester.pumpAndSettle();

        // Assert
        expect(
          find.text(
            'No se pudo descargar la actualización. Puedes abrir GitHub para descargarla manualmente.',
          ),
          findsOneWidget,
        );
        expect(find.text('Abrir en GitHub'), findsOneWidget);
        expect(find.text('Actualizar ahora'), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'shows permission notice and "Instalar APK" button when download succeeds and installDownloadedApk returns Right(false)',
      (WidgetTester tester) async {
        // Arrange
        final _FakeAppUpdateRepository repo = _FakeAppUpdateRepository(
          downloadResult: const Right<Failure, String>('/tmp/kesta_update.apk'),
          installResult: const Right<Failure, bool>(false),
        );
        await tester.pumpWidget(_buildDialogHost(info: baseInfo, repository: repo));
        await tester.tap(find.text('Abrir modal'));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.text('Actualizar ahora'));
        await tester.pumpAndSettle();

        // Assert
        expect(repo.installedPaths, <String>['/tmp/kesta_update.apk']);
        expect(
          find.text(
            "Activa 'Permitir desde esta fuente' en Ajustes y pulsa 'Instalar APK' para completar la actualización.",
          ),
          findsOneWidget,
        );
        expect(find.text('Instalar APK'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });
}
