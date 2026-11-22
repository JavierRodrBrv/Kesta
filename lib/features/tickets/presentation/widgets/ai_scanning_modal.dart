import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Modal dialog sincronizado con el ciclo de vida de la extracción IA.
/// - Permanece visible durante toda la llamada al backend / Gemini (sin cerrarse a los 3s).
/// - Muestra fases secuenciales dinámicas con micro-animaciones (Análisis visual -> Extracción de artículos -> Validación).
/// - Se cierra automáticamente tan pronto como la tarea finaliza (éxito o error).
Future<bool?> showAiScanningModal({
  required BuildContext context,
  required Future<bool> Function() scanTask,
  String title = 'Leyendo ticket con IA...',
  String? subtitle,
}) async {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    routeSettings: const RouteSettings(name: '/ai-scanning-dialog'),
    builder: (BuildContext dialogContext) {
      return PopScope(
        canPop: false,
        child: _AiScanningDialog(
          scanTask: scanTask,
          title: title,
          initialSubtitle: subtitle,
        ),
      );
    },
  );
}

class _AiScanningDialog extends StatefulWidget {
  const _AiScanningDialog({
    required this.scanTask,
    required this.title,
    this.initialSubtitle,
  });

  final Future<bool> Function() scanTask;
  final String title;
  final String? initialSubtitle;

  @override
  State<_AiScanningDialog> createState() => _AiScanningDialogState();
}

class _AiScanningDialogState extends State<_AiScanningDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  Timer? _stepTimer;
  int _currentStep = 0;
  bool _isDisposed = false;

  final List<String> _steps = const <String>[
    'Optimizando imagen y encuadre del ticket...',
    'Leyendo con Gemini Flash (detección de productos y precios)...',
    'Afinando precisión con modelo multimodal de respaldo...',
    'Validando totales, fecha y desglose de IVA...',
  ];

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Cambia de fase cada 2.5s mientras la llamada esté activa
    _stepTimer = Timer.periodic(const Duration(milliseconds: 2500), (Timer t) {
      if (mounted && !_isDisposed && _currentStep < _steps.length - 1) {
        setState(() => _currentStep++);
      }
    });

    // Ejecuta la llamada en segundo plano vinculada al ciclo de vida del modal
    _runTask();
  }

  Future<void> _runTask() async {
    // Breve micro-retraso para que la animación del diálogo sea fluida antes de empezar
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!mounted || _isDisposed) return;

    try {
      final bool success = await widget.scanTask();
      if (!mounted || _isDisposed) return;
      Navigator.of(context, rootNavigator: true).pop(success);
    } catch (_) {
      if (!mounted || _isDisposed) return;
      Navigator.of(context, rootNavigator: true).pop(false);
    }
  }

  void _onCancel() {
    _isDisposed = true;
    _stepTimer?.cancel();
    _pulseController.stop();
    Navigator.of(context, rootNavigator: true).pop(false);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _stepTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String currentStepText = _currentStep == 0 && widget.initialSubtitle != null
        ? widget.initialSubtitle!
        : _steps[_currentStep];

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.border,
            width: 1.2,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 32,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Icono pulsante con indicador circular
            Stack(
              alignment: Alignment.center,
              children: <Widget>[
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accent.withValues(alpha: 0.12),
                    ),
                  ),
                ),
                SizedBox(
                  width: 68,
                  height: 68,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accentText),
                  ),
                ),
                Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.accentText,
                  size: 30,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space20),

            // Título
            Text(
              widget.title,
              style: AppTextStyles.lg.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.space8),

            // Subtítulo con transición animada de fase
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                currentStepText,
                key: ValueKey<int>(_currentStep),
                style: AppTextStyles.sm.copyWith(
                  color: AppColors.textMuted,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppTokens.space20),

            // Indicador de 4 fases horizontales
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(4, (int index) {
                final bool isActive = index <= _currentStep;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isActive ? 24 : 10,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.accent : AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }),
            ),
            const SizedBox(height: AppTokens.space16),

            // Botón de cancelación
            TextButton(
              onPressed: _onCancel,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: AppColors.textMuted,
              ),
              child: Text(
                'Cancelar',
                style: AppTextStyles.xs.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum ScanFailureAction { retryCamera, retryGallery, manualEntry, cancel }

Future<ScanFailureAction?> showScanFailureBottomSheet({
  required BuildContext context,
  String? errorMessage,
}) {
  return showModalBottomSheet<ScanFailureAction>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) {
      return _ScanFailureSheet(errorMessage: errorMessage);
    },
  );
}

class _ScanFailureSheet extends StatelessWidget {
  const _ScanFailureSheet({this.errorMessage});

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Drag handle
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space20),

            // Icon & Title
            Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.document_scanner_outlined,
                    color: AppColors.warning,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Lectura dificultosa',
                        style: AppTextStyles.base.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        'La IA necesita un enfoque más cercano',
                        style: AppTextStyles.xs.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space16),

            // Explanation box
            Container(
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Al fotografiar el ticket entero de lejos, las letras térmicas pierden nitidez y la cabecera añade ruido innecesario.',
                style: AppTextStyles.xs.copyWith(
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space16),

            Text(
              'CONSEJOS PARA UN ESCANEO PERFECTO',
              style: AppTextStyles.xs.copyWith(
                color: AppColors.accentText,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTokens.space12),

            _buildTipRow(
              icon: Icons.crop_free_rounded,
              title: 'Acércate al cuerpo de productos',
              description:
                  'No necesitas capturar el CIF, dirección ni el pie del datáfono. Enfoca solo las líneas con precios.',
            ),
            const SizedBox(height: AppTokens.space8),
            _buildTipRow(
              icon: Icons.wb_sunny_outlined,
              title: 'Evita reflejos y brillos directos',
              description:
                  'El papel térmico refleja la luz y tapa los números. Si usas flash, haz la foto con una ligera inclinación.',
            ),
            const SizedBox(height: AppTokens.space8),
            _buildTipRow(
              icon: Icons.straighten_rounded,
              title: 'Alisa el papel en superficie plana',
              description:
                  'Colócalo sobre una mesa oscura para que el escáner detecte los bordes del papel sin cortar texto.',
            ),
            const SizedBox(height: AppTokens.space24),

            // Action buttons
            ElevatedButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(ScanFailureAction.retryCamera),
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: const Text('Reintentar foto (Acercar productos)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(ScanFailureAction.retryGallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                    label: const Text('De Galería'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.text,
                      side: BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(ScanFailureAction.manualEntry),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Crear a mano'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textMuted,
                      side: BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipRow({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: AppColors.accentText, size: 18),
        const SizedBox(width: AppTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: AppTextStyles.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: AppTextStyles.xs.copyWith(
                  color: AppColors.textMuted,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
