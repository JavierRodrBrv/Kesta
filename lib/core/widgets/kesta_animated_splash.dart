import 'dart:ui' show PathMetric;
import 'package:material_ui/material_ui.dart';

/// Branded 3-act animated splash screen for Kesta (Playtomic × Nike choreography):
/// 1. Unified `#0F1210` canvas (zero harsh box cutout) + emerald radial glow +
///    staggered stroke-draw of the Kesta basket bars & checkmark.
/// 2. Smooth upward lift of the logo + `KESTA` wordmark reveal with tightening
///    letter-spacing.
/// 3. Cinematic zoom-out & fade-through directly onto the already-hydrated app.
///
/// Pure Flutter `CustomPainter` + `PathMetric` (0 external packages, 120fps Impeller).
class KestaAnimatedSplashOverlay extends StatefulWidget {
  const KestaAnimatedSplashOverlay({
    required this.onFinished,
    super.key,
  });

  final VoidCallback onFinished;

  @override
  State<KestaAnimatedSplashOverlay> createState() =>
      _KestaAnimatedSplashOverlayState();
}

class _KestaAnimatedSplashOverlayState extends State<KestaAnimatedSplashOverlay>
    with SingleTickerProviderStateMixin {
  static const Color _kSplashBg = Color(0xFF0F1210);
  static const Duration _kTotalDuration = Duration(milliseconds: 2050);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _kTotalDuration,
    );
    _controller.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        widget.onFinished();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _interval(double t, double start, double end) {
    if (t <= start) return 0.0;
    if (t >= end) return 1.0;
    return Curves.easeOutCubic.transform((t - start) / (end - start));
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double t = _controller.value;

          // Act 1: Ambient glow + logo vector draw
          final double glowIn = _interval(t, 0.0, 0.36);
          final double bar1 = _interval(t, 0.04, 0.24);
          final double bar2 = _interval(t, 0.09, 0.29);
          final double bar3 = _interval(t, 0.14, 0.34);
          final double checkStroke = _interval(t, 0.14, 0.44);

          // Act 2: Lift logo & reveal KESTA wordmark
          final double lift = _interval(t, 0.40, 0.64);
          final double wordIn = _interval(t, 0.42, 0.66);

          // Act 3: Cinematic fade-through & subtle zoom-out
          final double exit = _interval(t, 0.78, 1.0);
          final double bgOpacity = (1.0 - exit).clamp(0.0, 1.0);
          final double contentOpacity = (1.0 - exit).clamp(0.0, 1.0);
          final double logoScale =
              (0.92 + (0.08 * _interval(t, 0.0, 0.36)) - (0.05 * lift) + (0.16 * exit));
          final double logoOffsetY = 14.0 - (24.0 * lift) - (8.0 * exit);
          final double wordSpacing = 11.0 - (5.2 * wordIn) + (1.8 * exit);
          final double wordOffsetY = 12.0 * (1.0 - wordIn) - (6.0 * exit);
          final double glowOpacity = (glowIn * (1.0 - exit) * 0.95).clamp(0.0, 1.0);

          return IgnorePointer(
            ignoring: exit > 0.5,
            child: Opacity(
              opacity: bgOpacity,
              child: ColoredBox(
                color: _kSplashBg,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      // Ambient Emerald radial glow
                      Opacity(
                        opacity: glowOpacity,
                        child: Transform.scale(
                          scale: 0.65 + (0.45 * glowIn) + (0.25 * exit),
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: <Color>[
                                  Color(0x4A38E29D),
                                  Color(0x140B8457),
                                  Color(0x000F1210),
                                ],
                                stops: <double>[0.0, 0.48, 0.76],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Logo + Wordmark column
                      Opacity(
                        opacity: contentOpacity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Transform.translate(
                              offset: Offset(0, logoOffsetY),
                              child: Transform.scale(
                                scale: logoScale,
                                child: CustomPaint(
                                  size: const Size(116, 96),
                                  painter: _KestaLogoSplashPainter(
                                    bar1: bar1,
                                    bar2: bar2,
                                    bar3: bar3,
                                    checkProgress: checkStroke,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Opacity(
                              opacity: wordIn,
                              child: Transform.translate(
                                offset: Offset(0, wordOffsetY),
                                child: Text(
                                  'KESTA',
                                  style: TextStyle(
                                    color: const Color(0xFFF2F6F4),
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: wordSpacing,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _KestaLogoSplashPainter extends CustomPainter {
  const _KestaLogoSplashPainter({
    required this.bar1,
    required this.bar2,
    required this.bar3,
    required this.checkProgress,
  });

  final double bar1;
  final double bar2;
  final double bar3;
  final double checkProgress;

  void _drawPartialPath(
    Canvas canvas,
    Path path,
    double progress,
    Paint glowPaint,
    Paint mainPaint,
  ) {
    if (progress <= 0.0) return;
    for (final PathMetric metric in path.computeMetrics()) {
      final Path segment = metric.extractPath(0.0, metric.length * progress);
      canvas.drawPath(segment, glowPaint);
      canvas.drawPath(segment, mainPaint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / 96.0;
    final double sy = size.height / 80.0;
    final double strokeWidth = 6.6 * sx;

    final Shader gradient = const LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: <Color>[
        Color(0xFF0B8457),
        Color(0xFF19C481),
        Color(0xFF5CF2B8),
      ],
      stops: <double>[0.0, 0.55, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final Paint mainPaint = Paint()
      ..shader = gradient
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint glowPaint = Paint()
      ..color = const Color(0x6638E29D)
      ..strokeWidth = strokeWidth * 1.45
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.0);

    // 3 horizontal basket bars
    final Path pBar1 = Path()
      ..moveTo(14 * sx, 28 * sy)
      ..lineTo(44 * sx, 28 * sy);
    final Path pBar2 = Path()
      ..moveTo(20 * sx, 42 * sy)
      ..lineTo(48 * sx, 42 * sy);
    final Path pBar3 = Path()
      ..moveTo(26 * sx, 56 * sy)
      ..lineTo(56 * sx, 56 * sy);

    // Basket right wall + Kesta checkmark
    final Path pBasketWall = Path()
      ..moveTo(26 * sx, 56 * sy)
      ..lineTo(58 * sx, 56 * sy)
      ..cubicTo(62 * sx, 56 * sy, 65 * sx, 53 * sy, 66 * sx, 49 * sy)
      ..lineTo(73 * sx, 24 * sy);

    final Path pCheck = Path()
      ..moveTo(44 * sx, 28 * sy)
      ..lineTo(55 * sx, 39 * sy)
      ..lineTo(82 * sx, 14 * sy);

    _drawPartialPath(canvas, pBar1, bar1, glowPaint, mainPaint);
    _drawPartialPath(canvas, pBar2, bar2, glowPaint, mainPaint);
    _drawPartialPath(canvas, pBar3, bar3, glowPaint, mainPaint);
    _drawPartialPath(canvas, pBasketWall, checkProgress, glowPaint, mainPaint);
    _drawPartialPath(canvas, pCheck, checkProgress, glowPaint, mainPaint);
  }

  @override
  bool shouldRepaint(covariant _KestaLogoSplashPainter oldDelegate) =>
      oldDelegate.bar1 != bar1 ||
      oldDelegate.bar2 != bar2 ||
      oldDelegate.bar3 != bar3 ||
      oldDelegate.checkProgress != checkProgress;
}
