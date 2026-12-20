import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_motion.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/app_update_info.dart';
import '../../domain/repositories/app_update_repository.dart';

/// Displays the Kesta application update modal dialog.
Future<void> showAppUpdateDialog(
  BuildContext context, {
  required AppUpdateInfo info,
  required AppUpdateRepository repository,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !info.isMandatory,
    builder: (BuildContext dialogContext) => AppUpdateDialog(
      info: info,
      repository: repository,
    ),
  );
}

/// Modal dialog that presents an available Kesta release, supports in-app APK
/// download + installation on Android, and falls back to GitHub Releases on iOS
/// or on download errors.
class AppUpdateDialog extends StatefulWidget {
  const AppUpdateDialog({
    required this.info,
    required this.repository,
    super.key,
  });

  final AppUpdateInfo info;
  final AppUpdateRepository repository;

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isDownloading = false;
  bool _isInstalling = false;
  bool _needsInstallPermission = false;
  bool _hasDownloadError = false;
  double _downloadProgress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedApkPath;

  bool get _canDirectInstallApk {
    if (kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    final String? url = widget.info.apkDownloadUrl;
    return url != null && url.trim().isNotEmpty;
  }

  Future<void> _startDownloadAndInstall() async {
    final String? apkUrl = widget.info.apkDownloadUrl;
    if (apkUrl == null || apkUrl.trim().isEmpty) {
      await _openReleasePage();
      return;
    }

    setState(() {
      _isDownloading = true;
      _hasDownloadError = false;
      _needsInstallPermission = false;
      _downloadProgress = 0.0;
      _receivedBytes = 0;
      _totalBytes = widget.info.apkSizeBytes ?? 0;
    });

    final Either<Failure, String> downloadResult = await widget.repository
        .downloadUpdateApk(
          downloadUrl: apkUrl,
          onProgress: (double progress, int receivedBytes, int totalBytes) {
            if (!mounted) return;
            setState(() {
              _downloadProgress = progress >= 0 ? progress.clamp(0.0, 1.0) : 0.0;
              _receivedBytes = receivedBytes;
              if (totalBytes > 0) {
                _totalBytes = totalBytes;
              }
            });
          },
        );

    if (!mounted) return;

    await downloadResult.fold(
      (Failure _) async {
        setState(() {
          _isDownloading = false;
          _hasDownloadError = true;
        });
      },
      (String apkPath) async {
        setState(() {
          _isDownloading = false;
          _downloadProgress = 1.0;
          _downloadedApkPath = apkPath;
        });
        await _installDownloadedApk(apkPath);
      },
    );
  }

  Future<void> _installDownloadedApk(String apkPath) async {
    setState(() {
      _isInstalling = true;
      _hasDownloadError = false;
    });

    final Either<Failure, bool> installResult = await widget.repository
        .installDownloadedApk(apkPath);

    if (!mounted) return;

    installResult.fold(
      (Failure _) {
        setState(() {
          _isInstalling = false;
          _hasDownloadError = true;
        });
      },
      (bool launchedInstaller) {
        setState(() {
          _isInstalling = false;
          _needsInstallPermission = !launchedInstaller;
        });
      },
    );
  }

  Future<void> _openReleasePage() async {
    final Uri? uri = Uri.tryParse(widget.info.releasePageUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _dismissForLater() async {
    await widget.repository.dismissVersion(widget.info.latestVersion);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  String _formatProgressLabel() {
    final int percent = (_downloadProgress * 100).round().clamp(0, 100);
    final String receivedLabel = _formatMegabytes(_receivedBytes);
    if (_totalBytes > 0) {
      final String totalLabel = _formatMegabytes(_totalBytes);
      return '$percent% · $receivedLabel / $totalLabel';
    }
    if (_receivedBytes > 0) {
      return receivedLabel;
    }
    return '$percent%';
  }

  String _formatMegabytes(int bytes) {
    final double mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String notes = widget.info.releaseNotes.trim().isNotEmpty
        ? widget.info.releaseNotes.trim()
        : l10n.updateDefaultNotes;
    final String apkSize = widget.info.formattedApkSize;
    final bool canDismiss = !widget.info.isMandatory && !_isDownloading;

    return PopScope(
      canPop: canDismiss,
      child: Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppTokens.borderLg),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space20,
          vertical: AppTokens.space24,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: AppTokens.borderMd,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.system_update_rounded,
                        color: AppColors.accentText,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.updateAvailableTitle,
                            style: AppTextStyles.baseSemiBold,
                          ),
                          const SizedBox(height: AppTokens.space4),
                          Wrap(
                            spacing: AppTokens.space8,
                            runSpacing: AppTokens.space4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.space8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: AppTokens.borderPill,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  l10n.updateVersionTransition(
                                    widget.info.currentVersion,
                                    widget.info.latestVersion,
                                  ),
                                  style: AppTextStyles.xs.copyWith(
                                    color: AppColors.accentText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (apkSize.isNotEmpty)
                                Text(apkSize, style: AppTextStyles.xs),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
                Text(
                  l10n.updateReleaseNotesLabel,
                  style: AppTextStyles.smMedium,
                ),
                const SizedBox(height: AppTokens.space8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTokens.space12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: AppTokens.borderMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: SingleChildScrollView(
                      child: Text(notes, style: AppTextStyles.sm),
                    ),
                  ),
                ),
                if (_isDownloading) ...<Widget>[
                  const SizedBox(height: AppTokens.space16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.updateDownloading,
                          style: AppTextStyles.xs.copyWith(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppTokens.space8),
                      Text(
                        _formatProgressLabel(),
                        style: AppTextStyles.xs.copyWith(
                          color: AppColors.accentText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space8),
                  AnimatedProgressBar(
                    value: _downloadProgress,
                    color: AppColors.accentText,
                  ),
                ],
                if (_needsInstallPermission &&
                    _downloadedApkPath != null) ...<Widget>[
                  const SizedBox(height: AppTokens.space16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTokens.space12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: AppTokens.borderMd,
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.security_rounded,
                          size: 18,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: AppTokens.space8),
                        Expanded(
                          child: Text(
                            l10n.updatePermissionNeeded,
                            style: AppTextStyles.xs.copyWith(
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_hasDownloadError) ...<Widget>[
                  const SizedBox(height: AppTokens.space16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTokens.space12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.12),
                      borderRadius: AppTokens.borderMd,
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: AppTokens.space8),
                        Expanded(
                          child: Text(
                            l10n.updateDownloadError,
                            style: AppTextStyles.xs.copyWith(
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.space20),
                if (_needsInstallPermission && _downloadedApkPath != null)
                  PrimaryGradientButton(
                    label: l10n.updateActionInstallAgain,
                    icon: Icons.install_mobile_rounded,
                    isLoading: _isInstalling,
                    onPressed: _isInstalling
                        ? null
                        : () => _installDownloadedApk(_downloadedApkPath!),
                  )
                else if (_hasDownloadError || !_canDirectInstallApk)
                  PrimaryGradientButton(
                    label: l10n.updateActionOpenGithub,
                    icon: Icons.open_in_new_rounded,
                    onPressed: _openReleasePage,
                  )
                else
                  PrimaryGradientButton(
                    label: l10n.updateActionNow,
                    icon: Icons.download_rounded,
                    isLoading: _isDownloading || _isInstalling,
                    onPressed: (_isDownloading || _isInstalling)
                        ? null
                        : _startDownloadAndInstall,
                  ),
                if (canDismiss) ...<Widget>[
                  const SizedBox(height: AppTokens.space12),
                  SecondaryActionButton(
                    label: l10n.updateActionLater,
                    onPressed: _dismissForLater,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
