import 'package:equatable/equatable.dart';

/// Immutable domain entity describing an available application update.
final class AppUpdateInfo extends Equatable {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseNotes,
    required this.releasePageUrl,
    this.apkDownloadUrl,
    this.apkSizeBytes,
    this.isMandatory = false,
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) => AppUpdateInfo(
    currentVersion: json['currentVersion'] as String? ?? '',
    latestVersion: json['latestVersion'] as String? ?? '',
    releaseNotes: json['releaseNotes'] as String? ?? '',
    releasePageUrl: json['releasePageUrl'] as String? ?? '',
    apkDownloadUrl: json['apkDownloadUrl'] as String?,
    apkSizeBytes: (json['apkSizeBytes'] as num?)?.toInt(),
    isMandatory: json['isMandatory'] as bool? ?? false,
  );

  final String currentVersion;
  final String latestVersion;
  final String releaseNotes;
  final String releasePageUrl;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;
  final bool isMandatory;

  /// Human-readable APK size (e.g. `"29.4 MB"`), or `""` when unknown/empty.
  String get formattedApkSize {
    final int? bytes = apkSizeBytes;
    if (bytes == null || bytes <= 0) return '';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  AppUpdateInfo copyWith({
    String? currentVersion,
    String? latestVersion,
    String? releaseNotes,
    String? releasePageUrl,
    String? apkDownloadUrl,
    int? apkSizeBytes,
    bool? isMandatory,
  }) => AppUpdateInfo(
    currentVersion: currentVersion ?? this.currentVersion,
    latestVersion: latestVersion ?? this.latestVersion,
    releaseNotes: releaseNotes ?? this.releaseNotes,
    releasePageUrl: releasePageUrl ?? this.releasePageUrl,
    apkDownloadUrl: apkDownloadUrl ?? this.apkDownloadUrl,
    apkSizeBytes: apkSizeBytes ?? this.apkSizeBytes,
    isMandatory: isMandatory ?? this.isMandatory,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'currentVersion': currentVersion,
    'latestVersion': latestVersion,
    'releaseNotes': releaseNotes,
    'releasePageUrl': releasePageUrl,
    'apkDownloadUrl': apkDownloadUrl,
    'apkSizeBytes': apkSizeBytes,
    'isMandatory': isMandatory,
  };

  @override
  List<Object?> get props => <Object?>[
    currentVersion,
    latestVersion,
    releaseNotes,
    releasePageUrl,
    apkDownloadUrl,
    apkSizeBytes,
    isMandatory,
  ];
}
