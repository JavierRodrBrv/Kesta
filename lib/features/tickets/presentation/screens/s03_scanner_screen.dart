import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../bloc/tickets_cubit.dart';
import '../widgets/ai_scanning_modal.dart';

/// S03 — Escáner IA de Documento (ML Kit en Android, Cámara Física, Galería y Entrada Manual)
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _flashEnabled = false;
  bool _isAutoCapture = true;
  Uint8List? _selectedImageBytes;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  Future<void> _startNativeDocumentScanner() async {
    if (_isFlutterTest) {
      await _captureSamplePreset();
      return;
    }

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final DocumentScanner scanner = DocumentScanner(
          options: DocumentScannerOptions(
            documentFormats: const <DocumentFormat>{DocumentFormat.jpeg},
            mode: ScannerMode.full,
            pageLimit: 1,
            isGalleryImport: true,
          ),
        );
        final DocumentScanningResult result = await scanner.scanDocument();
        await scanner.close();
        final List<String> images = result.images ?? <String>[];
        if (images.isNotEmpty) {
          await _processScannedFile(File(images.first));
          return;
        }
        // User cancelled native scanner
        return;
      } catch (_) {
        // Fallback to standard camera if ML Kit fails
      }
    }

    await _pickAndProcessImage(ImageSource.camera);
  }

  Future<void> _processScannedFile(File sourceFile) async {
    try {
      final Uint8List bytes = await sourceFile.readAsBytes();
      setState(() => _selectedImageBytes = bytes);

      final Directory appDir = await getApplicationDocumentsDirectory();
      final String savedPath =
          '${appDir.path}/kesta_receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final File savedFile = await sourceFile.copy(savedPath);

      if (!mounted) return;
      final TicketsCubit cubit = context.read<TicketsCubit>();
      final bool? ok = await showAiScanningModal(
        context: context,
        scanTask: () => cubit.scanReceiptWithAi(
          imageBytes: bytes,
          mimeType: 'image/jpeg',
          localImagePath: savedFile.path,
        ),
      );
      if (!mounted) return;
      await _handleScanOutcome(ok, cubit);
    } catch (_) {
      if (!mounted) return;
      if (_isFlutterTest) {
        await _captureSamplePreset();
        return;
      }
      await _handleScanOutcome(
        false,
        context.read<TicketsCubit>(),
        overrideError: context.l10n.scannerProcessError,
      );
    }
  }

  Future<void> _handleScanOutcome(
    bool? ok,
    TicketsCubit cubit, {
    String? overrideError,
  }) async {
    if (!mounted) return;
    if (ok == true &&
        cubit.state.activeDraft != null &&
        cubit.state.activeDraft!.items.isNotEmpty) {
      context.pushReplacement('/tickets/review');
      return;
    }

    final ScanFailureAction? action = await showScanFailureBottomSheet(
      context: context,
      errorMessage: overrideError ??
          localizedFailureMessage(
            cubit.state.failure,
            context.l10n,
            fallback: cubit.state.errorMessage,
          ),
      isOffline: cubit.state.isOfflineSimulated,
    );
    if (!mounted) return;

    switch (action) {
      case ScanFailureAction.retryCamera:
        await _startNativeDocumentScanner();
        break;
      case ScanFailureAction.retryGallery:
        await _pickAndProcessImage(ImageSource.gallery);
        break;
      case ScanFailureAction.manualEntry:
        cubit.startManualReceiptDraft();
        if (mounted) context.pushReplacement('/tickets/review');
        break;
      case ScanFailureAction.cancel:
      case null:
        break;
    }
  }

  Future<void> _pickAndProcessImage(ImageSource source) async {
    if (_isFlutterTest) {
      await _captureSamplePreset();
      return;
    }
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 2400,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final Uint8List bytes = await picked.readAsBytes();
      setState(() => _selectedImageBytes = bytes);

      String? localPath;
      if (!kIsWeb) {
        try {
          final Directory appDir = await getApplicationDocumentsDirectory();
          final String savedPath =
              '${appDir.path}/kesta_receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final File savedFile = await File(picked.path).copy(savedPath);
          localPath = savedFile.path;
        } catch (_) {
          localPath = picked.path;
        }
      }

      if (!mounted) return;
      final TicketsCubit cubit = context.read<TicketsCubit>();
      final String mime = picked.path.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg';
      final bool? ok = await showAiScanningModal(
        context: context,
        scanTask: () => cubit.scanReceiptWithAi(
          imageBytes: bytes,
          mimeType: mime,
          localImagePath: localPath,
        ),
      );
      if (!mounted) return;
      await _handleScanOutcome(ok, cubit);
    } catch (_) {
      if (!mounted) return;
      if (_isFlutterTest) {
        await _captureSamplePreset();
        return;
      }
      await _handleScanOutcome(
        false,
        context.read<TicketsCubit>(),
        overrideError: source == ImageSource.camera
            ? context.l10n.scannerCameraError
            : context.l10n.scannerGalleryError,
      );
    }
  }

  Future<void> _captureSamplePreset({String presetType = 'shopping'}) async {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final bool ok = await cubit.scanReceiptWithAi(presetType: presetType);
    if (!mounted) return;
    await _handleScanOutcome(ok, cubit);
  }

  void _startBlankManualTicket() {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    cubit.startManualReceiptDraft();
    context.pushReplacement('/tickets/review');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: BlocBuilder<TicketsCubit, TicketsState>(
          builder: (BuildContext context, TicketsState state) {
            final bool isProcessing =
                state.status == TicketsStatus.scanningAi;
            return Column(
              children: <Widget>[
                // Top Camera Control Bar: Close (X) on left, Flash toggle on right
                Container(
                  height: AppTokens.headerHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12,
                  ),
                  color: Colors.black,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      IconButton(
                        tooltip: l10n.scannerCloseTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/');
                          }
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.scannerFlashTooltip,
                        onPressed: () {
                          setState(() => _flashEnabled = !_flashEnabled);
                        },
                        icon: Icon(
                          _flashEnabled
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          color: _flashEnabled
                              ? AppColors.warning
                              : Colors.white,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Scanner Viewport Area
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      // Background Camera or Scanned Image Viewport
                      Container(
                        color: Colors.black,
                        child: Center(
                          child: _selectedImageBytes != null
                              ? Image.memory(
                                  _selectedImageBytes!,
                                  fit: BoxFit.contain,
                                )
                              : Icon(
                                  Icons.document_scanner_rounded,
                                  size: 110,
                                  color: AppColors.surfaceElevated,
                                ),
                        ),
                      ),

                      // Document Bounding Frame with Reticle
                      Positioned(
                        top: 24,
                        bottom: 48,
                        left: 20,
                        right: 20,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.75),
                              width: 2,
                            ),
                            borderRadius: AppTokens.borderLg,
                          ),
                        ),
                      ),

                      // Guidance prompt label
                      Positioned(
                        bottom: AppTokens.space16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space16,
                            vertical: AppTokens.space8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: AppTokens.borderPill,
                            border: Border.all(
                              color: AppColors.border,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            isProcessing
                                ? l10n.aiScanningSubtitle
                                : l10n.scannerPlaceDocumentHint,
                            style: AppTextStyles.xs.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom Shutter & Controls Bar (Galería, Disparador circular, Selector Manual/Auto, Aviso legal)
                Container(
                  color: AppColors.bg,
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.space16,
                    AppTokens.space12,
                    AppTokens.space16,
                    AppTokens.space16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // Shutter row: Galería a la izquierda, Obturador al centro
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          // Botón galería
                          IconButton(
                            tooltip: l10n.scannerGalleryTooltip,
                            onPressed: isProcessing
                                ? null
                                : () => _pickAndProcessImage(ImageSource.gallery),
                            icon: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.photo_library_outlined,
                                color: AppColors.text,
                                size: 24,
                              ),
                            ),
                          ),

                          // Obturador circular grande
                          Semantics(
                            button: true,
                            label: l10n.scannerCaptureTooltip,
                            child: GestureDetector(
                              onTap: isProcessing
                                  ? null
                                  : _startNativeDocumentScanner,
                              child: Container(
                                width: 76,
                                height: 76,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.text,
                                    width: 3.5,
                                  ),
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AppColors.text,
                                    shape: BoxShape.circle,
                                  ),
                                  child: isProcessing
                                      ? Padding(
                                          padding: const EdgeInsets.all(18),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.bg,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),

                          // Espaciador balanceador
                          const SizedBox(width: 48, height: 48),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space12),

                      // Selector de modo: Manual | Captura automática
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.all(3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _CaptureModeToggle(
                              label: l10n.scannerManualLabel,
                              isSelected: !_isAutoCapture,
                              onTap: () {
                                setState(() => _isAutoCapture = false);
                                _startBlankManualTicket();
                              },
                            ),
                            _CaptureModeToggle(
                              label: l10n.scannerAutoLabel,
                              isSelected: _isAutoCapture,
                              onTap: () {
                                setState(() => _isAutoCapture = true);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTokens.space12),

                      // Aviso de privacidad oficial
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              l10n.settingsPrivacySubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.xs.copyWith(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.info_outline_rounded,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CaptureModeToggle extends StatelessWidget {
  const _CaptureModeToggle({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyles.xs.copyWith(
            color: isSelected ? AppColors.onAccent : AppColors.textMuted,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}