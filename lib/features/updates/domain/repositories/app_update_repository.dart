import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/app_update_info.dart';

/// Pure domain contract for checking, downloading, installing, and dismissing
/// application updates.
abstract interface class AppUpdateRepository {
  /// Checks whether a newer release is available.
  /// Returns `Right(null)` when up to date or within the dismissal cooldown.
  Future<Either<Failure, AppUpdateInfo?>> checkForUpdate({
    bool ignoreDismissed = false,
  });

  /// Downloads the APK from [downloadUrl] and reports progress via [onProgress].
  /// Returns the local file path of the downloaded APK.
  Future<Either<Failure, String>> downloadUpdateApk({
    required String downloadUrl,
    required void Function(double progress, int receivedBytes, int totalBytes)
    onProgress,
  });

  /// Triggers native installation for the APK located at [filePath].
  Future<Either<Failure, bool>> installDownloadedApk(String filePath);

  /// Marks [version] as dismissed by the user to enforce cooldown behavior.
  Future<void> dismissVersion(String version);
}
