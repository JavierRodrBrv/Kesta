import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../localization/l10n_extension.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'theme_transition_host.dart';

/// Option A — Branded Kesta Auth Loading Overlay.
/// Displays a frosted Obsidian/Light backdrop with 4 animated viewfinder corners,
/// the Kesta icon, a sweeping Electric Indigo laser line, and localized status text.
class KestaAuthLoadingOverlay extends StatefulWidget {
  const KestaAuthLoadingOverlay({super.key});

  @override
  State<KestaAuthLoadingOverlay> createState() =>
      _KestaAuthLoadingOverlayState();
}

class _KestaAuthLoadingOverlayState extends State<KestaAuthLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _laserController;
  Timer? _stepTimer;
  int _stepIndex = 0;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    if (!_isFlutterTest) {
      _laserController.repeat(reverse: true);
      _stepTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
        if (!mounted) return;
        setState(() => _stepIndex = (_stepIndex + 1) % 3);
      });
    } else {
      _laserController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _laserController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
    final List<String> steps = <String>[
      l10n.authLoadingVerifying,
      l10n.authLoadingSyncing,
      l10n.authLoadingPreparing,
    ];

    return AbsorbPointer(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: AppColors.bg.withValues(alpha: 0.82),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 104,
                height: 104,
                child: AnimatedBuilder(
                  animation: _laserController,
                  builder: (BuildContext context, Widget? child) {
                    final double t = Curves.easeInOut.transform(
                      _laserController.value,
                    );
                    final double cornerScale = 1.0 + (0.04 * (1 - (2 * t - 1).abs()));
                    return Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Transform.scale(
                          scale: cornerScale,
                          child: CustomPaint(
                            size: const Size(104, 104),
                            painter: _ViewfinderCornersPainter(
                              color: AppColors.accentText,
                            ),
                          ),
                        ),
                        child!,
                        Positioned(
                          top: 12 + (t * 76),
                          left: 8,
                          right: 8,
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              borderRadius: AppTokens.borderPill,
                              gradient: LinearGradient(
                                colors: <Color>[
                                  AppColors.accentText.withValues(alpha: 0.0),
                                  AppColors.accentText,
                                  Colors.white,
                                  AppColors.accentText,
                                  AppColors.accentText.withValues(alpha: 0.0),
                                ],
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.accent.withValues(alpha: 0.85),
                                  blurRadius: 12,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                  child: ClipRRect(
                    borderRadius: AppTokens.borderLg,
                    child: Image.asset(
                      'assets/icon/kesta_icon.png',
                      width: 64,
                      height: 64,
                      errorBuilder: (_, _, _) => Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: AppTokens.borderLg,
                        ),
                        child: const Icon(
                          Icons.shopping_basket_rounded,
                          color: AppColors.onAccent,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space24),
              AnimatedSwitcher(
                duration: AppTokens.motionBase,
                child: Text(
                  steps[_stepIndex],
                  key: ValueKey<int>(_stepIndex),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.lg.copyWith(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                l10n.authLoadingSubtitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.xs.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewfinderCornersPainter extends CustomPainter {
  const _ViewfinderCornersPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const double len = 20;
    const double r = 10;

    // Top-left
    final Path tl = Path()
      ..moveTo(0, len)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(len, 0);
    canvas.drawPath(tl, paint);

    // Top-right
    final Path tr = Path()
      ..moveTo(size.width - len, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, len);
    canvas.drawPath(tr, paint);

    // Bottom-left
    final Path bl = Path()
      ..moveTo(0, size.height - len)
      ..lineTo(0, size.height - r)
      ..quadraticBezierTo(0, size.height, r, size.height)
      ..lineTo(len, size.height);
    canvas.drawPath(bl, paint);

    // Bottom-right
    final Path br = Path()
      ..moveTo(size.width - len, size.height)
      ..lineTo(size.width - r, size.height)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width,
        size.height - r,
      )
      ..lineTo(size.width, size.height - len);
    canvas.drawPath(br, paint);
  }

  @override
  bool shouldRepaint(covariant _ViewfinderCornersPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Option D — Home Receipt Skeleton Shimmer List.
/// Mirrors the real `ReceiptSummaryCard` geometry using Kesta surface/border
/// tokens and a smooth Electric Indigo tinted shimmer wave.
class ReceiptSkeletonList extends StatefulWidget {
  const ReceiptSkeletonList({this.itemCount = 5, super.key});

  final int itemCount;

  @override
  State<ReceiptSkeletonList> createState() => _ReceiptSkeletonListState();
}

class _ReceiptSkeletonListState extends State<ReceiptSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    if (!_isFlutterTest) {
      _shimmerController.repeat();
    } else {
      _shimmerController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (BuildContext context, Widget? _) {
        final double slide = (_shimmerController.value * 2.4) - 1.2;
        return Column(
          children: List<Widget>.generate(widget.itemCount, (int index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.space12),
              child: Container(
                padding: const EdgeInsets.all(AppTokens.space16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppTokens.borderLg,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: <Widget>[
                    _ShimmerBox(
                      width: 44,
                      height: 44,
                      radius: AppTokens.borderMd,
                      slide: slide,
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _ShimmerBox(
                            width: index.isEven ? 140 : 116,
                            height: 13,
                            radius: AppTokens.borderPill,
                            slide: slide,
                          ),
                          const SizedBox(height: AppTokens.space8),
                          _ShimmerBox(
                            width: index.isEven ? 96 : 110,
                            height: 10,
                            radius: AppTokens.borderPill,
                            slide: slide,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        _ShimmerBox(
                          width: 58,
                          height: 14,
                          radius: AppTokens.borderPill,
                          slide: slide,
                        ),
                        const SizedBox(height: AppTokens.space8),
                        _ShimmerBox(
                          width: 42,
                          height: 10,
                          radius: AppTokens.borderPill,
                          slide: slide,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({
    required this.width,
    required this.height,
    required this.radius,
    required this.slide,
  });

  final double width;
  final double height;
  final BorderRadius radius;
  final double slide;

  @override
  Widget build(BuildContext context) {
    final Color base = AppColors.surfaceElevated;
    final Color highlight = Color.lerp(
      AppColors.surfaceElevated,
      AppColors.accentText,
      0.22,
    )!;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment(slide - 0.8, -0.2),
          end: Alignment(slide + 0.8, 0.2),
          colors: <Color>[base, highlight, base],
          stops: const <double>[0.1, 0.5, 0.9],
        ),
      ),
    );
  }
}
