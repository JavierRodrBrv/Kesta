import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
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

  static const List<Map<String, dynamic>> _slides = <Map<String, dynamic>>[
    <String, dynamic>{
      'badge': 'TE DAMOS LA BIENVENIDA',
      'title': 'Tus tickets, bajo control',
      'desc':
          'Escanea cualquier ticket de compra y deja que la IA extraiga tienda, fecha y productos por ti. Sin teclear.',
      'icon': Icons.document_scanner_rounded,
      'color': Color(0xFF0B8457),
    },
    <String, dynamic>{
      'badge': 'AHORRA DE VERDAD',
      'title': 'Compara precios entre tiendas',
      'desc':
          'Descubre dónde compras más barato cada producto y cuánto ha subido de precio con el tiempo.',
      'icon': Icons.trending_up_rounded,
      'color': Color(0xFF4F67F0),
    },
    <String, dynamic>{
      'badge': 'PLANIFICA',
      'title': 'Presupuestos y categorías',
      'desc':
          'Fija un presupuesto mensual, clasifica tu gasto por categorías y recibe avisos antes de pasarte.',
      'icon': Icons.pie_chart_rounded,
      'color': Color(0xFFF59E0B),
    },
    <String, dynamic>{
      'badge': 'TU PRIMER PASO',
      'title': 'Escanea tu primer ticket',
      'desc':
          'Solo una foto. Nuestra IA se encarga de catalogar el comercio, los artículos y el IVA al instante.',
      'icon': Icons.auto_awesome_rounded,
      'color': Color(0xFF10B981),
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _currentPage == _slides.length - 1;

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
              // Header con botón Saltar / Cerrar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Paso ${_currentPage + 1} de ${_slides.length}',
                    style: AppTextStyles.xs.copyWith(color: AppColors.textMuted),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      isLast ? 'Cerrar' : 'Saltar',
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
                  itemCount: _slides.length,
                  onPageChanged: (int p) => setState(() => _currentPage = p),
                  itemBuilder: (BuildContext ctx, int i) {
                    final Map<String, dynamic> slide = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: (slide['color'] as Color).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            slide['icon'] as IconData,
                            size: 40,
                            color: slide['color'] as Color,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space20),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: AppTokens.borderPill,
                          ),
                          child: Text(
                            slide['badge'] as String,
                            style: AppTextStyles.xs.copyWith(
                              color: AppColors.accentText,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        Text(
                          slide['title'] as String,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.lg,
                        ),
                        const SizedBox(height: AppTokens.space12),
                        Text(
                          slide['desc'] as String,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.sm.copyWith(color: AppColors.textMuted),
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
                  _slides.length,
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
              SizedBox(
                width: double.infinity,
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
                          'Escanear mi primer ticket',
                          style: AppTextStyles.baseSemiBold,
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
                        child: Text('Siguiente', style: AppTextStyles.baseSemiBold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal de Política de Privacidad (RGPD)
Future<void> showPrivacyModal(BuildContext context) async {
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
                Text('Política de Privacidad', style: AppTextStyles.lg),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            Divider(color: AppColors.border),
            Expanded(
              child: ListView(
                controller: scroll,
                children: <Widget>[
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
                Text('EULA — Condiciones de Uso', style: AppTextStyles.lg),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            Divider(color: AppColors.border),
            Expanded(
              child: ListView(
                controller: scroll,
                children: <Widget>[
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

  Future<void> launchSupportEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      queryParameters: <String, String>{
        'subject': 'Consulta SmartTickets',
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
                'No se pudo abrir la app de correo. Dirección copiada: $supportEmail',
                style: AppTextStyles.smMedium,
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
              'Dirección copiada: $supportEmail. ¡Escríbenos!',
              style: AppTextStyles.smMedium,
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
              'Contáctanos',
              textAlign: TextAlign.center,
              style: AppTextStyles.lg,
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              '¿Tienes dudas, sugerencias o has detectado algún problema? Estamos aquí para ayudarte.',
              textAlign: TextAlign.center,
              style: AppTextStyles.sm.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppTokens.space20),
            InkWell(
              borderRadius: AppTokens.borderMd,
              onTap: () async {
                Navigator.of(ctx).pop();
                await launchSupportEmail();
              },
              child: Container(
                padding: const EdgeInsets.all(AppTokens.space16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: AppTokens.borderMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.email_rounded, color: AppColors.accentText),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Text(
                        supportEmail,
                        style: AppTextStyles.baseSemiBold,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.copy_rounded, color: AppColors.textMuted),
                      tooltip: 'Copiar correo',
                      onPressed: () {
                        Clipboard.setData(const ClipboardData(text: supportEmail));
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.accent,
                            content: Text(
                              'Correo copiado al portapapeles: $supportEmail',
                              style: AppTextStyles.smMedium,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space20),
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
              icon: const Icon(Icons.send_rounded),
              label: Text(
                'Abrir app de correo ($supportEmail)',
                style: AppTextStyles.baseSemiBold,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}