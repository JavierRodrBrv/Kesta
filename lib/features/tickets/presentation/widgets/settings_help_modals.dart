import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_motion.dart';
import '../../../../l10n/app_localizations.dart';
import 'add_ticket_bottom_sheet.dart';

/// Modal interactivo para el Tutorial de la aplicación (recreación del Onboarding original).
/// Al pulsar "Escanear mi primer ticket", cierra el diálogo y abre directamente el escáner de cámara.
Future<void> showTutorialDialog(BuildContext context) async {
  final bool? shouldScan = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext ctx) => const _TutorialDialogContent(),
  );
  if (shouldScan == true && context.mounted) {
    await triggerCameraScan(context);
  }
}

class _TutorialDialogContent extends StatefulWidget {
  const _TutorialDialogContent();

  @override
  State<_TutorialDialogContent> createState() => _TutorialDialogContentState();
}

class _TutorialDialogContentState extends State<_TutorialDialogContent> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<({String badge, String title, String desc, IconData icon, Color color})>
        slides =
        <({String badge, String title, String desc, IconData icon, Color color})>[
      (
        badge: l10n.tutorialStep1Tag,
        title: l10n.tutorialStep1Title,
        desc: l10n.tutorialStep1Desc,
        icon: Icons.document_scanner_rounded,
        color: const Color(0xFF0B8457),
      ),
      (
        badge: l10n.tutorialStep2Tag,
        title: l10n.tutorialStep2Title,
        desc: l10n.tutorialStep2Desc,
        icon: Icons.trending_up_rounded,
        color: const Color(0xFF4F67F0),
      ),
      (
        badge: l10n.tutorialStep3Tag,
        title: l10n.tutorialStep3Title,
        desc: l10n.tutorialStep3Desc,
        icon: Icons.pie_chart_rounded,
        color: const Color(0xFFF59E0B),
      ),
      (
        badge: l10n.tutorialStep4Tag,
        title: l10n.tutorialStep4Title,
        desc: l10n.tutorialStep4Desc,
        icon: Icons.auto_awesome_rounded,
        color: const Color(0xFF10B981),
      ),
    ];

    final bool isLast = _currentPage == slides.length - 1;
    final bool isFirst = _currentPage == 0;

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppTokens.borderLg),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            children: <Widget>[
              // Header con botón Cerrar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '${_currentPage + 1} / ${slides.length}',
                    style: AppTextStyles.xs.copyWith(color: AppColors.textMuted),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      l10n.actionClose,
                      style: AppTextStyles.xs.copyWith(color: AppColors.accentText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space12),

              // PageView de Slides
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (int p) => setState(() => _currentPage = p),
                  itemBuilder: (BuildContext ctx, int i) {
                    final ({
                      String badge,
                      String title,
                      String desc,
                      IconData icon,
                      Color color,
                    }) slide = slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        _AnimatedTutorialBadge(
                          key: ValueKey<int>(i),
                          slideIndex: i,
                          icon: slide.icon,
                          color: slide.color,
                        ),
                        const SizedBox(height: AppTokens.space16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: AppTokens.borderPill,
                          ),
                          child: Text(
                            slide.badge,
                            style: AppTextStyles.xs.copyWith(
                              color: AppColors.accentText,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.lg,
                        ),
                        const SizedBox(height: AppTokens.space12),
                        Text(
                          slide.desc,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.sm.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              // Dots indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(
                  slides.length,
                  (int i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentPage == i ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentPage == i
                          ? AppColors.accentText
                          : AppColors.borderInput,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space20),

              // Bottom Actions
              Row(
                children: <Widget>[
                  if (!isFirst) ...<Widget>[
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.text,
                        side: BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space16,
                          vertical: 14,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppTokens.borderMd,
                        ),
                      ),
                      onPressed: () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: Text(
                        l10n.actionPrevious,
                        style: AppTextStyles.smMedium,
                      ),
                    ),
                    const SizedBox(width: AppTokens.space12),
                  ],
                  Expanded(
                    child: isLast
                        ? ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.onAccent,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppTokens.borderMd,
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).pop(true);
                            },
                            icon: const Icon(Icons.camera_alt_rounded),
                            label: Text(
                              l10n.tutorialStartScanning,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.baseSemiBold.copyWith(
                                color: AppColors.onAccent,
                              ),
                            ),
                          )
                        : ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.onAccent,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppTokens.borderMd,
                              ),
                            ),
                            onPressed: () {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: Text(
                              l10n.actionNext,
                              style: AppTextStyles.baseSemiBold.copyWith(
                                color: AppColors.onAccent,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated tutorial icon badge with bespoke choreographed motion per slide.
/// Plays smoothly on slide entrance and replays playfully when tapped.
class _AnimatedTutorialBadge extends StatefulWidget {
  const _AnimatedTutorialBadge({
    required this.slideIndex,
    required this.icon,
    required this.color,
    super.key,
  });

  final int slideIndex;
  final IconData icon;
  final Color color;

  @override
  State<_AnimatedTutorialBadge> createState() => _AnimatedTutorialBadgeState();
}

class _AnimatedTutorialBadgeState extends State<_AnimatedTutorialBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _replay() {
    HapticFeedback.selectionClick();
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Color color = widget.color;

    return TactilePress(
      pressedScale: 0.92,
      child: GestureDetector(
        onTap: _replay,
        child: SizedBox(
          width: 84,
          height: 84,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? _) {
              final double t = reduceMotion ? 1.0 : _controller.value;

              // Outer sonar halo pulse (0.0 -> 0.55)
              final double pulseT = (t / 0.55).clamp(0.0, 1.0);
              final double pulseScale =
                  0.82 + 0.34 * Curves.easeOutCubic.transform(pulseT);
              final double pulseOpacity =
                  (1.0 - Curves.easeOut.transform(pulseT)) * 0.45;

              // Core badge pop-in (0.0 -> 0.38)
              final double popT = (t / 0.38).clamp(0.0, 1.0);
              final double badgeScale =
                  0.78 + 0.22 * Curves.easeOutBack.transform(popT);

              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: <Widget>[
                  // Soft expanding sonar ring
                  if (!reduceMotion && pulseOpacity > 0.01)
                    Transform.scale(
                      scale: pulseScale,
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color.withValues(alpha: pulseOpacity),
                            width: 2,
                          ),
                        ),
                      ),
                    ),

                  // Circular progress arc for Slide 3 (Pie Chart)
                  if (widget.slideIndex == 2)
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: CustomPaint(
                        painter: _ArcRingPainter(
                          color: color,
                          progress: Curves.easeOutCubic.transform(
                            ((t - 0.1) / 0.75).clamp(0.0, 1.0),
                          ),
                        ),
                      ),
                    ),

                  // Main glowing gradient badge
                  Transform.scale(
                    scale: badgeScale,
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            color.withValues(alpha: 0.24),
                            color.withValues(alpha: 0.08),
                          ],
                        ),
                        border: Border.all(
                          color: color.withValues(alpha: 0.38),
                          width: 1.4,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: color.withValues(alpha: 0.22),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            _buildAnimatedIcon(t, color),
                            // Laser scan sweep for Slide 1 (Scanner)
                            if (widget.slideIndex == 0 && !reduceMotion)
                              _buildScannerBeam(t, color),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Rising highlight dot for Slide 2 (Trending Up)
                  if (widget.slideIndex == 1 && !reduceMotion)
                    _buildTrendSpark(t, color),

                  // Orbiting mini sparkles for Slide 4 (Auto Awesome)
                  if (widget.slideIndex == 3 && !reduceMotion)
                    ..._buildOrbitSparkles(t, color),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedIcon(double t, Color color) {
    final Widget baseIcon = Icon(widget.icon, size: 40, color: color);

    return switch (widget.slideIndex) {
      // Slide 1: Crisp scanner settle + gentle pulse on beam pass
      0 => Transform.scale(
          scale: 1.0 + 0.05 * math.sin(t * math.pi * 2) * (1.0 - t * 0.4),
          child: baseIcon,
        ),
      // Slide 2: Diagonal upward glide with spring overshoot
      1 => Transform.translate(
          offset: Offset(
            -10 * (1.0 - Curves.easeOutBack.transform((t / 0.55).clamp(0.0, 1.0))),
            10 * (1.0 - Curves.easeOutBack.transform((t / 0.55).clamp(0.0, 1.0))),
          ),
          child: baseIcon,
        ),
      // Slide 3: Smooth pie-chart spin into place
      2 => Transform.rotate(
          angle: -0.45 *
              math.pi *
              (1.0 - Curves.easeOutBack.transform((t / 0.65).clamp(0.0, 1.0))),
          child: baseIcon,
        ),
      // Slide 4: Joyful AI sparkle tilt & pop
      _ => Transform.rotate(
          angle: 0.14 * math.sin(t * math.pi * 3) * (1.0 - t),
          child: Transform.scale(
            scale: 0.85 +
                0.15 * Curves.easeOutBack.transform((t / 0.5).clamp(0.0, 1.0)),
            child: baseIcon,
          ),
        ),
    };
  }

  Widget _buildScannerBeam(double t, Color color) {
    // Sweeps down then back up across the icon between t = 0.15 and t = 0.92
    if (t < 0.12 || t > 0.96) return const SizedBox.shrink();
    final double beamT = ((t - 0.12) / 0.84).clamp(0.0, 1.0);
    final double yNorm = math.sin(beamT * math.pi * 2) * 0.5;
    final double fade = math.sin(beamT * math.pi).clamp(0.0, 1.0);

    return Transform.translate(
      offset: Offset(0, yNorm * 44),
      child: Opacity(
        opacity: fade * 0.9,
        child: Container(
          width: 56,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: AppTokens.borderPill,
            gradient: LinearGradient(
              colors: <Color>[
                color.withValues(alpha: 0.0),
                color,
                AppColors.onAccent,
                color,
                color.withValues(alpha: 0.0),
              ],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: color.withValues(alpha: 0.75),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrendSpark(double t, Color color) {
    final double sparkT = ((t - 0.35) / 0.55).clamp(0.0, 1.0);
    if (sparkT <= 0.0) return const SizedBox.shrink();
    final double scale = Curves.easeOutBack.transform(sparkT);
    return Positioned(
      top: 12,
      right: 12,
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.surface, width: 2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: color.withValues(alpha: 0.6),
                blurRadius: 8,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildOrbitSparkles(double t, Color color) {
    final List<({double angle, double dist, double delay, double size})> stars =
        <({double angle, double dist, double delay, double size})>[
      (angle: -math.pi * 0.25, dist: 42, delay: 0.18, size: 14),
      (angle: -math.pi * 0.82, dist: 40, delay: 0.30, size: 11),
      (angle: math.pi * 0.32, dist: 42, delay: 0.42, size: 10),
    ];

    return stars.map((({double angle, double dist, double delay, double size}) s) {
      final double localT = ((t - s.delay) / 0.45).clamp(0.0, 1.0);
      final double pop = Curves.easeOutBack.transform(localT);
      final double dx = math.cos(s.angle) * s.dist * pop;
      final double dy = math.sin(s.angle) * s.dist * pop;

      return Transform.translate(
        offset: Offset(dx, dy),
        child: Opacity(
          opacity: localT.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: pop,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: s.size,
              color: color,
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _ArcRingPainter extends CustomPainter {
  const _ArcRingPainter({
    required this.color,
    required this.progress,
  });

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;
    final Paint paint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final Rect rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(2),
      -math.pi / 2,
      math.pi * 2 * 0.78 * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArcRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

/// Modal de Política de Privacidad (RGPD)
Future<void> showPrivacyModal(BuildContext context) async {
  final AppLocalizations l10n = context.l10n;
  final bool isEn = l10n.localeName == 'en';
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext ctx) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (BuildContext _, ScrollController scroll) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          children: <Widget>[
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.settingsPrivacyTitle,
                    style: AppTextStyles.lg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: l10n.actionClose,
                  icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            Divider(color: AppColors.border),
            Expanded(
              child: ListView(
                controller: scroll,
                children: isEn
                    ? <Widget>[
                        Text(
                          'Last updated: 2026-11-03\n',
                          style: AppTextStyles.xs,
                        ),
                        Text(
                          '1. Data Controller',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Kesta App ("we", "the app") processes your personal data with strict confidentiality in compliance with the General Data Protection Regulation (EU GDPR 2016/679).\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '2. Data We Collect',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• Account Information: Name and email address provided when signing in with Google or email.\n'
                          '• Receipt Data: Photos of receipts, total amounts, line items, store names, and VAT breakdown.\n'
                          '• User Preferences: Language, default currency, and visual theme preference.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '3. AI Processing and Extraction',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Receipt images are transmitted encrypted via TLS 1.3 to our private Supabase Edge Function for OCR and generative AI extraction.\n'
                          '• We never sell or share your photos with advertising companies.\n'
                          '• Images are processed exclusively to generate your personal spending breakdown.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '4. Offline-First Mode',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'When offline mode is active, your receipts and analytics remain stored exclusively on your mobile device without communicating with external servers.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '5. Your Rights & Full Data Deletion',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You have the right to access, export to CSV, and permanently delete your data at any time.\n'
                          'You can use the "Delete account and data" button in Settings to irreversibly erase all your receipts from both the cloud and your device.\n\n'
                          'DPO Contact: andaluzcode@gmail.com',
                          style: AppTextStyles.sm,
                        ),
                        const SizedBox(height: 32),
                      ]
                    : <Widget>[
                        Text(
                          'Última actualización: 2026-11-03\n',
                          style: AppTextStyles.xs,
                        ),
                        Text(
                          '1. Responsable del Tratamiento',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Kesta App ("nosotros", "la aplicación") trata tus datos con la máxima confidencialidad bajo los principios del Reglamento General de Protección de Datos (RGPD UE 2016/679).\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '2. Datos que Recopilamos',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• Información de Cuenta: Nombre y correo electrónico facilitados al autenticarte con Google o email.\n'
                          '• Datos de Tickets: Fotografías de recibos, importes totales, desgloses de artículos, comercio y desglose de IVA.\n'
                          '• Preferencias de Usuario: Idioma, moneda por defecto y preferencia de tema visual.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '3. Procesamiento y Extracción con Inteligencia Artificial',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Las imágenes de los tickets se envían de forma cifrada mediante TLS 1.3 a nuestra Edge Function privada en Supabase para el procesamiento OCR e IA generativa.\n'
                          '• No vendemos ni compartimos tus fotos con empresas de publicidad.\n'
                          '• Las imágenes se procesan exclusivamente para generar tu desglose de gastos personal.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '4. Modo Sin Conexión (Offline-First)',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Cuando el modo sin conexión está activado, tus tickets y analíticas permanecen exclusivamente almacenados en tu dispositivo móvil sin comunicación con servidores externos.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '5. Tus Derechos y Borrado Total de Datos',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tienes derecho a acceder, exportar en CSV y eliminar tus datos permanentemente en cualquier momento.\n'
                          'Puedes usar el botón "Eliminar cuenta y datos" en Ajustes para borrar de forma irreversible todos tus tickets de la nube y del dispositivo.\n\n'
                          'Contacto DPO: andaluzcode@gmail.com',
                          style: AppTextStyles.sm,
                        ),
                        const SizedBox(height: 32),
                      ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Modal de Términos de Licencia de Usuario Final (EULA)
Future<void> showEulaModal(BuildContext context) async {
  final AppLocalizations l10n = context.l10n;
  final bool isEn = l10n.localeName == 'en';
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext ctx) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (BuildContext _, ScrollController scroll) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          children: <Widget>[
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.settingsEulaTitle,
                    style: AppTextStyles.lg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: l10n.actionClose,
                  icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            Divider(color: AppColors.border),
            Expanded(
              child: ListView(
                controller: scroll,
                children: isEn
                    ? <Widget>[
                        Text(
                          'End-User License Agreement (EULA)\n',
                          style: AppTextStyles.xs,
                        ),
                        Text(
                          '1. License Grant',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Kesta grants you a limited, revocable, non-exclusive, non-transferable license to download, install, and use the app for personal or professional expense tracking.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '2. Data Ownership',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You retain all rights and ownership over your receipt photos, invoices, and extracted accounting records. Kesta claims no copyright or ownership over your financial data.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '3. Tax & Accounting Disclaimer',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'The app uses AI vision models to suggest tax rates and VAT breakdowns. You are responsible for verifying the accuracy of extracted amounts and complying with tax regulations in your jurisdiction.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '4. Fair Use & Quotas',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'The Freemium service is subject to fair-use policies to prevent abuse or denial-of-service attacks against AI processing backends.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '5. Legal Contact',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'For legal inquiries or notices regarding this agreement: legal@kestaapp.com',
                          style: AppTextStyles.sm,
                        ),
                        const SizedBox(height: 32),
                      ]
                    : <Widget>[
                        Text(
                          'Acuerdo de Licencia para el Usuario Final (EULA)\n',
                          style: AppTextStyles.xs,
                        ),
                        Text(
                          '1. Concesión de Licencia',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Kesta concede al usuario una licencia limitada, revocable, no exclusiva e intransferible para descargar, instalar y utilizar la aplicación para fines de gestión personal o profesional de gastos.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '2. Propiedad de los Datos',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Usted conserva todos los derechos y propiedad sobre las fotos de sus recibos, facturas y datos contables extraídos. Kesta no reclama ningún derecho de autor ni titularidad sobre su información financiera.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '3. Exención de Responsabilidad Tributaria',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'La aplicación utiliza modelos de visión por inteligencia artificial para sugerir tipos impositivos y desgloses de IVA. El usuario es responsable de verificar la exactitud de los importes y de cumplir con las obligaciones tributarias de su jurisdicción (AEAT u organismos equivalentes).\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '4. Uso Aceptable y Cuotas',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'El servicio Freemium está sujeto a políticas de uso razonable para evitar abusos o ataques de denegación de servicio contra los motores de IA.\n',
                          style: AppTextStyles.sm,
                        ),
                        Text(
                          '5. Contacto Legal',
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Para consultas legales o notificaciones relativas a este contrato: legal@kestaapp.com',
                          style: AppTextStyles.sm,
                        ),
                        const SizedBox(height: 32),
                      ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Modal de Contáctanos
Future<void> showContactModal(BuildContext context) async {
  const String supportEmail = 'andaluzcode@gmail.com';
  final AppLocalizations l10n = context.l10n;

  Future<void> launchSupportEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      queryParameters: <String, String>{
        'subject': 'Consulta KestaApp',
      },
    );
    try {
      final bool launched = await launchUrl(
        emailUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await Clipboard.setData(const ClipboardData(text: supportEmail));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.accent,
              content: Text(
                l10n.contactMailCopiedFallback,
                style: AppTextStyles.smMedium.copyWith(
                  color: AppColors.onAccent,
                ),
              ),
            ),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: supportEmail));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.accent,
            content: Text(
              l10n.contactMailCopiedFallback,
              style: AppTextStyles.smMedium.copyWith(
                color: AppColors.onAccent,
              ),
            ),
          ),
        );
      }
    }
  }

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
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
            Text(
              l10n.contactModalTitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.lg,
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              l10n.contactModalDesc,
              textAlign: TextAlign.center,
              style: AppTextStyles.sm.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppTokens.space24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppTokens.borderMd,
                ),
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await launchSupportEmail();
              },
              icon: const Icon(Icons.email_rounded),
              label: Text(
                l10n.contactOpenMailApp,
                style: AppTextStyles.baseSemiBold.copyWith(
                  color: AppColors.onAccent,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}