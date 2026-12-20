import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/app_update_info.dart';
import '../../domain/repositories/app_update_repository.dart';
import '../../domain/usecases/compare_semver_usecase.dart';

/// GitHub Releases backed implementation of [AppUpdateRepository].
final class GithubAppUpdateRepository implements AppUpdateRepository {
  GithubAppUpdateRepository({
    this.owner = 'JavierRodrBrv',
    this.repo = 'Kesta',
    CompareSemVerUseCase? semVer,
    HttpClient? httpClient,
    Future<String> Function()? currentVersionProvider,
    DateTime Function()? nowProvider,
    Duration cooldown = const Duration(hours: 24),
    MethodChannel? updaterChannel,
  }) : _semVer = semVer ?? const CompareSemVerUseCase(),
       _injectedHttpClient = httpClient,
       _currentVersionProvider =
           currentVersionProvider ?? _defaultCurrentVersionProvider,
       _nowProvider = nowProvider ?? DateTime.now,
       _cooldown = cooldown,
       _updaterChannel = updaterChannel ?? _defaultUpdaterChannel;

  static const String _userAgent = 'KestaApp';
  static const String _githubAcceptHeader = 'application/vnd.github+json';
  static const String _forceMarker = '[FORCE]';
  static const String _apkFileName = 'kesta_update.apk';
  static const Duration _checkTimeout = Duration(seconds: 5);
  static const Duration _downloadConnectionTimeout = Duration(seconds: 15);
  static const String _dismissedVersionKey =
      'kesta_dismissed_update_version_v1';
  static const String _dismissedAtKey = 'kesta_dismissed_update_at_v1';
  static const MethodChannel _defaultUpdaterChannel = MethodChannel(
    'com.kestaapp.kesta_app/updater',
  );

  final String owner;
  final String repo;
  final CompareSemVerUseCase _semVer;
  final HttpClient? _injectedHttpClient;
  final Future<String> Function() _currentVersionProvider;
  final DateTime Function() _nowProvider;
  final Duration _cooldown;
  final MethodChannel _updaterChannel;

  static Future<String> _defaultCurrentVersionProvider() =>
      PackageInfo.fromPlatform().then((PackageInfo info) => info.version);

  /// Parses a GitHub Releases API JSON payload into an [AppUpdateInfo] if the
  /// release version is strictly newer than [currentVersion]; otherwise `null`.
  @visibleForTesting
  static AppUpdateInfo? parseReleaseJson(
    Map<String, dynamic> json, {
    required String currentVersion,
    CompareSemVerUseCase? semVer,
  }) {
    final String rawTag = (json['tag_name'] as String?)?.trim() ?? '';
    if (rawTag.isEmpty) return null;

    final String latestVersion = _stripLeadingV(rawTag);
    if (latestVersion.isEmpty) return null;

    final CompareSemVerUseCase comparator =
        semVer ?? const CompareSemVerUseCase();
    if (!comparator.isNewer(current: currentVersion, latest: latestVersion)) {
      return null;
    }

    final String rawBody = (json['body'] as String?) ?? '';
    final bool isMandatory = rawBody.contains(_forceMarker);
    final String releaseNotes = _sanitizeReleaseNotes(rawBody);
    final String releasePageUrl = (json['html_url'] as String?)?.trim() ?? '';

    String? apkDownloadUrl;
    int? apkSizeBytes;
    final Object? rawAssets = json['assets'];
    if (rawAssets is List<dynamic>) {
      for (final Object? item in rawAssets) {
        if (item is Map<String, dynamic>) {
          final String name = (item['name'] as String?)?.trim() ?? '';
          if (name.toLowerCase().endsWith('.apk')) {
            final String url =
                (item['browser_download_url'] as String?)?.trim() ?? '';
            if (url.isNotEmpty) {
              apkDownloadUrl = url;
              apkSizeBytes = (item['size'] as num?)?.toInt();
              break;
            }
          }
        }
      }
    }

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      releaseNotes: releaseNotes,
      releasePageUrl: releasePageUrl,
      apkDownloadUrl: apkDownloadUrl,
      apkSizeBytes: apkSizeBytes,
      isMandatory: isMandatory,
    );
  }

  static String _stripLeadingV(String version) {
    if (version.startsWith('v') || version.startsWith('V')) {
      return version.substring(1).trim();
    }
    return version;
  }

  static String _sanitizeReleaseNotes(String raw) {
    final String withoutForce = raw.replaceAll(_forceMarker, '');
    final List<String> lines = withoutForce.split(RegExp(r'\r?\n'));
    final List<String> cleaned = <String>[];

    for (final String rawLine in lines) {
      String line = rawLine.trim();
      if (line.isEmpty) continue;
      final String lower = line.toLowerCase();
      if (lower.contains('full changelog') ||
          lower.startsWith("## what's changed") ||
          lower.startsWith('## new contributors')) {
        continue;
      }
      line = line.replaceFirst(RegExp(r'^#{1,6}\s+'), '');
      if (line.startsWith('- ') || line.startsWith('* ')) {
        line = '• ${line.substring(2).trim()}';
      }
      line = line
          .replaceAll('**', '')
          .replaceAll('__', '')
          .replaceAll('`', '')
          .trim();
      if (line.isNotEmpty) {
        cleaned.add(line);
      }
    }

    return cleaned.join('\n');
  }

  @override
  Future<Either<Failure, AppUpdateInfo?>> checkForUpdate({
    bool ignoreDismissed = false,
  }) async {
    if (kIsWeb) {
      return const Right<Failure, AppUpdateInfo?>(null);
    }

    final HttpClient client = _injectedHttpClient ?? HttpClient();
    final bool ownsClient = _injectedHttpClient == null;
    if (ownsClient) {
      client.connectionTimeout = _checkTimeout;
    }

    try {
      final Uri uri = Uri.https(
        'api.github.com',
        '/repos/$owner/$repo/releases/latest',
      );
      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(_checkTimeout);
      request.headers.set(HttpHeaders.acceptHeader, _githubAcceptHeader);
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);

      final HttpClientResponse response = await request.close().timeout(
        _checkTimeout,
      );
      final String body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_checkTimeout);

      if (response.statusCode != HttpStatus.ok) {
        return Left<Failure, AppUpdateInfo?>(
          ServerFailure(
            'GitHub Releases respondió con HTTP ${response.statusCode}.',
          ),
        );
      }

      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return const Left<Failure, AppUpdateInfo?>(
          ServerFailure('Formato de respuesta inválido al comprobar versión.'),
        );
      }

      final String currentVersion = await _currentVersionProvider();
      final AppUpdateInfo? info = parseReleaseJson(
        decoded,
        currentVersion: currentVersion,
        semVer: _semVer,
      );

      if (info == null) {
        return const Right<Failure, AppUpdateInfo?>(null);
      }

      if (!ignoreDismissed && !info.isMandatory) {
        final bool isDismissed = await _isDismissedWithinCooldown(
          info.latestVersion,
        );
        if (isDismissed) {
          return const Right<Failure, AppUpdateInfo?>(null);
        }
      }

      return Right<Failure, AppUpdateInfo?>(info);
    } on TimeoutException {
      return const Left<Failure, AppUpdateInfo?>(
        NetworkFailure(
          'Tiempo de espera agotado al comprobar actualizaciones.',
          AppErrorCode.serverTimeout,
        ),
      );
    } on SocketException catch (e) {
      return Left<Failure, AppUpdateInfo?>(
        NetworkFailure('Sin conexión al comprobar actualizaciones: ${e.message}'),
      );
    } on HandshakeException catch (e) {
      return Left<Failure, AppUpdateInfo?>(
        NetworkFailure(
          'Error de conexión segura al comprobar actualizaciones: ${e.message}',
        ),
      );
    } on HttpException catch (e) {
      return Left<Failure, AppUpdateInfo?>(
        NetworkFailure(
          'Error HTTP al comprobar actualizaciones: ${e.message}',
        ),
      );
    } on FormatException catch (e) {
      return Left<Failure, AppUpdateInfo?>(
        ServerFailure(
          'No se pudo interpretar la respuesta de actualización: ${e.message}',
        ),
      );
    } catch (e) {
      return Left<Failure, AppUpdateInfo?>(
        ServerFailure('No se pudo comprobar si hay actualizaciones: $e'),
      );
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  @override
  Future<Either<Failure, String>> downloadUpdateApk({
    required String downloadUrl,
    required void Function(double progress, int receivedBytes, int totalBytes)
    onProgress,
  }) async {
    if (kIsWeb) {
      return const Left<Failure, String>(
        ServerFailure('La descarga directa de APK no está soportada en web.'),
      );
    }

    final Uri? uri = Uri.tryParse(downloadUrl);
    if (uri == null || !uri.hasScheme) {
      return const Left<Failure, String>(
        ServerFailure('La URL de descarga de la actualización no es válida.'),
      );
    }

    final HttpClient client = _injectedHttpClient ?? HttpClient();
    final bool ownsClient = _injectedHttpClient == null;
    if (ownsClient) {
      client.connectionTimeout = _downloadConnectionTimeout;
    }

    IOSink? sink;
    bool sinkClosed = false;

    try {
      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(_downloadConnectionTimeout);
      request.followRedirects = true;
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);

      final HttpClientResponse response = await request.close().timeout(
        _downloadConnectionTimeout,
      );

      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return Left<Failure, String>(
          ServerFailure(
            'Error al descargar el APK (HTTP ${response.statusCode}).',
          ),
        );
      }

      final Directory tempDir = await getTemporaryDirectory();
      final File file = File('${tempDir.path}/$_apkFileName');
      sink = file.openWrite(mode: FileMode.writeOnly);

      final int totalBytes = response.contentLength;
      int receivedBytes = 0;

      await for (final List<int> chunk in response) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        final double progress = totalBytes > 0
            ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
            : -1.0;
        onProgress(progress, receivedBytes, totalBytes);
      }

      await sink.flush();
      await sink.close();
      sinkClosed = true;

      return Right<Failure, String>(file.path);
    } on TimeoutException {
      return const Left<Failure, String>(
        NetworkFailure(
          'Tiempo de espera agotado al descargar la actualización.',
          AppErrorCode.serverTimeout,
        ),
      );
    } on SocketException catch (e) {
      return Left<Failure, String>(
        NetworkFailure(
          'Sin conexión durante la descarga del APK: ${e.message}',
        ),
      );
    } on HandshakeException catch (e) {
      return Left<Failure, String>(
        NetworkFailure(
          'Error de conexión segura al descargar el APK: ${e.message}',
        ),
      );
    } on HttpException catch (e) {
      return Left<Failure, String>(
        NetworkFailure('Error HTTP al descargar el APK: ${e.message}'),
      );
    } catch (e) {
      return Left<Failure, String>(
        ServerFailure('No se pudo descargar el APK de actualización: $e'),
      );
    } finally {
      if (sink != null && !sinkClosed) {
        try {
          await sink.close();
        } catch (_) {
          // Ignore close errors during failure cleanup.
        }
      }
      if (ownsClient) {
        client.close();
      }
    }
  }

  @override
  Future<Either<Failure, bool>> installDownloadedApk(String filePath) async {
    try {
      final bool? launched = await _updaterChannel.invokeMethod<bool>(
        'installApk',
        <String, dynamic>{'filePath': filePath},
      );
      return Right<Failure, bool>(launched == true);
    } on MissingPluginException catch (e) {
      return Left<Failure, bool>(
        ServerFailure(
          'Instalador nativo de APK no disponible: ${e.message ?? e.toString()}',
        ),
      );
    } on PlatformException catch (e) {
      return Left<Failure, bool>(
        ServerFailure(
          'Error al lanzar el instalador de APK: ${e.message ?? e.code}',
        ),
      );
    } catch (e) {
      return Left<Failure, bool>(
        ServerFailure('No se pudo iniciar la instalación del APK: $e'),
      );
    }
  }

  @override
  Future<void> dismissVersion(String version) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dismissedVersionKey, version);
      await prefs.setInt(
        _dismissedAtKey,
        _nowProvider().millisecondsSinceEpoch,
      );
    } catch (_) {
      // Non-fatal persistence failure; never throw out of repository.
    }
  }

  Future<bool> _isDismissedWithinCooldown(String version) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? dismissedVersion = prefs.getString(_dismissedVersionKey);
      final int? dismissedAtMs = prefs.getInt(_dismissedAtKey);
      if (dismissedVersion == null || dismissedAtMs == null) {
        return false;
      }
      if (dismissedVersion != version) {
        return false;
      }
      final DateTime now = _nowProvider();
      final DateTime dismissedAt = DateTime.fromMillisecondsSinceEpoch(
        dismissedAtMs,
      );
      final Duration elapsed = now.difference(dismissedAt);
      return !elapsed.isNegative && elapsed < _cooldown;
    } catch (_) {
      return false;
    }
  }
}
