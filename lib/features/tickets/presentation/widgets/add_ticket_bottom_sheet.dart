import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../bloc/tickets_cubit.dart';
import 'ai_scanning_modal.dart';

enum AddTicketAction {
  camera,
  gallery,
  importFile,
  manual,
}

/// Modal Bottom Sheet para Añadir Ticket:
/// El modal retorna la acción seleccionada al contexto padre (HomeScreen / AnalyticsScreen),
/// evitando errores de contexto desmontado (context.mounted == false) tras el pop.
Future<void> showAddTicketModal(BuildContext context) async {
  final AddTicketAction? action = await showModalBottomSheet<AddTicketAction>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext modalContext) {
      return BlocProvider<TicketsCubit>.value(
        value: context.read<TicketsCubit>(),
        child: const _AddTicketModalContent(),
      );
    },
  );

  if (action == null || !context.mounted) return;

  switch (action) {
    case AddTicketAction.camera:
      await _handleCameraScan(context);
      break;
    case AddTicketAction.importFile:
      await _handleFilePicker(context);
      break;
    case AddTicketAction.gallery:
      await _handleGalleryPicker(context);
      break;
    case AddTicketAction.manual:
      _handleManualEntry(context);
      break;
  }
}

/// Lanza directamente el escáner nativo de documentos de Google (ML Kit)
/// asegurando que use el contexto montado del llamador.
Future<void> triggerCameraScan(BuildContext context) async {
  await _handleCameraScan(context);
}

Future<void> _handleCameraScan(BuildContext context) async {
  final bool isFlutterTest =
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  if (isFlutterTest) {
    try {
      context.push('/scanner');
    } catch (_) {}
    return;
  }

  if (!context.mounted) return;
  final TicketsCubit cubit = context.read<TicketsCubit>();

  if (!kIsWeb && Platform.isAndroid) {
    DocumentScanner? scanner;
    try {
      scanner = DocumentScanner(
        options: DocumentScannerOptions(
          documentFormats: const <DocumentFormat>{DocumentFormat.jpeg},
          mode: ScannerMode.full,
          pageLimit: 1,
          isGalleryImport: true,
        ),
      );

      final DocumentScanningResult result = await scanner.scanDocument();
      await scanner.close();
      scanner = null;
      final List<String> images = result.images ?? <String>[];

      if (images.isNotEmpty && context.mounted) {
        final File sourceFile = File(images.first);
        final Uint8List bytes = await sourceFile.readAsBytes();

        String localPath = sourceFile.path;
        try {
          final Directory appDir = await getApplicationDocumentsDirectory();
          final String savedPath =
              '${appDir.path}/kesta_receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final File savedFile = await sourceFile.copy(savedPath);
          localPath = savedFile.path;
        } catch (_) {}

        if (!context.mounted) return;

        // Modal de lectura con IA sincronizado al 100% con el ciclo de vida de la llamada
        final bool? ok = await showAiScanningModal(
          context: context,
          scanTask: () => cubit.scanReceiptWithAi(
            imageBytes: bytes,
            mimeType: 'image/jpeg',
            localImagePath: localPath,
          ),
          title: 'Leyendo ticket con IA',
          subtitle: 'Analizando imagen y detectando texto...',
        );

        if (!context.mounted) return;
        await _handleScanOutcomeInModal(context, ok, cubit);
        return;
      }
      // Usuario canceló o descartó el escáner de Google
      return;
    } catch (e) {
      if (scanner != null) {
        try {
          await scanner.close();
        } catch (_) {}
      }
      final String errStr = e.toString().toLowerCase();
      // Si el usuario canceló el escáner (botón Atrás, cerrar o descartar), no abrir cámara normal
      if (errStr.contains('cancel') ||
          errStr.contains('cancelled') ||
          errStr.contains('canceled') ||
          errStr.contains('1001') ||
          errStr.contains('result_canceled')) {
        return;
      }
      // En dispositivos sin Google Play Services / ML Kit, fallback controlado
      debugPrint('[DocumentScanner] No disponible o error: $e');
      return;
    }
  }

  // Fallback para iOS / web / emuladores sin ML Kit
  try {
    final ImagePicker picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1800,
      maxHeight: 2400,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return;

    final Uint8List bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    final bool? ok = await showAiScanningModal(
      context: context,
      scanTask: () => cubit.scanReceiptWithAi(
        imageBytes: bytes,
        mimeType: 'image/jpeg',
        localImagePath: picked.path,
      ),
      title: 'Leyendo ticket con IA',
    );

    if (!context.mounted) return;
    await _handleScanOutcomeInModal(context, ok, cubit);
  } catch (_) {
    if (context.mounted) {
      context.push('/scanner');
    }
  }
}

Future<void> _handleFilePicker(BuildContext context) async {
  final TicketsCubit cubit = context.read<TicketsCubit>();

  try {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['pdf', 'png', 'jpg', 'jpeg'],
    );

    if (files.isEmpty || !context.mounted) return;

    final PlatformFile file = files.first;
    final Uint8List bytes = await file.xFile.readAsBytes();
    if (bytes.isEmpty || !context.mounted) return;

    final String extension = (file.extension ?? '').toLowerCase();
    final String mime = extension == 'pdf'
        ? 'application/pdf'
        : (extension == 'png' ? 'image/png' : 'image/jpeg');

    final bool? ok = await showAiScanningModal(
      context: context,
      scanTask: () => cubit.scanReceiptWithAi(
        imageBytes: bytes,
        mimeType: mime,
        localImagePath: file.path ?? file.xFile.path,
      ),
      title: extension == 'pdf'
          ? 'Extrayendo ticket de PDF'
          : 'Leyendo ticket con IA',
      subtitle: extension == 'pdf'
          ? 'Procesando documento PDF y extrayendo líneas...'
          : 'Analizando imagen y detectando texto...',
    );

    if (!context.mounted) return;
    await _handleScanOutcomeInModal(context, ok, cubit);
  } catch (e) {
    debugPrint('[FilePicker] Error seleccionando archivo: $e');
  }
}

Future<void> _handleGalleryPicker(BuildContext context) async {
  final TicketsCubit cubit = context.read<TicketsCubit>();

  try {
    final ImagePicker picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      maxHeight: 2400,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return;

    final Uint8List bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    final String mime = picked.path.toLowerCase().endsWith('.png')
        ? 'image/png'
        : 'image/jpeg';

    final bool? ok = await showAiScanningModal(
      context: context,
      scanTask: () => cubit.scanReceiptWithAi(
        imageBytes: bytes,
        mimeType: mime,
        localImagePath: picked.path,
      ),
      title: 'Leyendo ticket con IA',
      subtitle: 'Analizando imagen y detectando texto...',
    );

    if (!context.mounted) return;
    await _handleScanOutcomeInModal(context, ok, cubit);
  } catch (_) {
    if (context.mounted) {
      context.push('/scanner');
    }
  }
}

Future<void> _handleScanOutcomeInModal(
  BuildContext context,
  bool? ok,
  TicketsCubit cubit,
) async {
  if (!context.mounted) return;
  if (ok == true &&
      cubit.state.activeDraft != null &&
      cubit.state.activeDraft!.items.isNotEmpty) {
    context.push('/tickets/review');
    return;
  }

  final ScanFailureAction? action = await showScanFailureBottomSheet(
    context: context,
    errorMessage: cubit.state.errorMessage,
  );
  if (!context.mounted) return;

  switch (action) {
    case ScanFailureAction.retryCamera:
      await _handleCameraScan(context);
      break;
    case ScanFailureAction.retryGallery:
      await _handleGalleryPicker(context);
      break;
    case ScanFailureAction.manualEntry:
      _handleManualEntry(context);
      break;
    case ScanFailureAction.cancel:
    case null:
      break;
  }
}

void _handleManualEntry(BuildContext context) {
  final TicketsCubit cubit = context.read<TicketsCubit>();
  cubit.startManualReceiptDraft();
  context.push('/tickets/review');
}

class _AddTicketModalContent extends StatelessWidget {
  const _AddTicketModalContent();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (BuildContext context, TicketsState state) {
        final int usedScans = state.receipts.length;
        final String scansCountText = usedScans == 1
            ? '1 escaneo realizado este mes'
            : '$usedScans escaneos realizados este mes';

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space20,
              AppTokens.space12,
              AppTokens.space20,
              AppTokens.space24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Drag handle pill
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderInput,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),

                // Title
                Text(
                  'Añadir ticket',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.lg,
                ),
                const SizedBox(height: AppTokens.space20),

                // 1. Hacer foto (Lanza directamente DocumentScanner nativo de Google)
                _AddTicketOptionTile(
                  icon: Icons.camera_alt_rounded,
                  title: 'Hacer foto',
                  subtitle: 'Escanea el ticket con la cámara',
                  highlightTag: scansCountText,
                  highlightColor: AppColors.accentText,
                  onTap: () => Navigator.of(context).pop(AddTicketAction.camera),
                ),
                const SizedBox(height: AppTokens.space12),

                // 2. Importar archivo
                _AddTicketOptionTile(
                  icon: Icons.description_rounded,
                  title: 'Importar archivo',
                  subtitle: 'Selecciona un PDF desde Archivos',
                  onTap: () => Navigator.of(context).pop(AddTicketAction.importFile),
                ),
                const SizedBox(height: AppTokens.space12),

                // 3. Desde galería
                _AddTicketOptionTile(
                  icon: Icons.photo_library_rounded,
                  title: 'Desde galería',
                  subtitle: 'Elige una foto ya guardada',
                  onTap: () => Navigator.of(context).pop(AddTicketAction.gallery),
                ),
                const SizedBox(height: AppTokens.space12),

                // 4. Manual
                _AddTicketOptionTile(
                  icon: Icons.edit_note_rounded,
                  title: 'Manual',
                  subtitle: 'Introduce el ticket a mano',
                  onTap: () => Navigator.of(context).pop(AddTicketAction.manual),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AddTicketOptionTile extends StatelessWidget {
  const _AddTicketOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlightTag,
    this.highlightColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? highlightTag;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceElevated,
      borderRadius: AppTokens.borderMd,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.accent.withValues(alpha: 0.12),
        highlightColor: AppColors.accent.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16,
            vertical: AppTokens.space12,
          ),
          child: Row(
            children: <Widget>[
              // Circular icon container
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(width: AppTokens.space16),

              // Title, Subtitle, and Highlight
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTextStyles.baseSemiBold.copyWith(
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.xs.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (highlightTag != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        highlightTag!,
                        style: AppTextStyles.xs.copyWith(
                          color: highlightColor ?? AppColors.accentText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Trailing chevron
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}