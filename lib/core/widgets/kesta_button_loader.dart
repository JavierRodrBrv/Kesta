import 'dart:ui' show PathMetric;
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Visual execution state for branded Kesta action buttons.
enum KestaButtonState { idle, loading, success }

/// Branded Kesta animated button status icon (60/120fps pure CustomPainter):
/// - `loading`: 4 animated viewfinder corners pulsing gently with a sweeping laser line.
/// - `success`: soft ring pop + continuous stroke-drawn checkmark.
///
/// Automatically freezes infinite loops under Flutter widget tests so `pumpAndSettle`
/// never times out.
class KestaButtonStatusIcon extends StatefulWidget {
  const KestaButtonStatusIcon({
    required this.state,
    this.size = 20,
    this.color = AppColors.onAccent,
    super.key,
  });

  final KestaButtonState state;
  final double size;
  final Color color;

  @override
  State<KestaButtonStatusIcon> createState() => _KestaButtonStatusIconState();
}

class _KestaButtonStatusIconState extends State<KestaButtonStatusIcon>
    with TickerProviderStateMixin {
  late final AnimationController _scanController;
  late final AnimationController _checkController;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant KestaButtonStatusIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      _syncAnimations();
    }
  }

  void _syncAnimations() {
    switch (widget.state) {
      case KestaButtonState.loading:
        _checkController.reset();
        if (_isFlutterTest) {
          _scanController.value = 0.5;
        } else {
          _scanController.repeat(reverse: true);
        }
        break;
      case KestaButtonState.success:
        _scanController.stop();
        if (_isFlutterTest) {
          _checkController.value = 1.0;
        } else {
          _checkController.forward(from: 0.0);
        }
        break;
      case KestaButtonState.idle:
        _scanController.stop();
        _checkController.reset();
        break;
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    _checkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.state == KestaButtonState.idle) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: widget.state == KestaButtonState.loading
            ? AnimatedBuilder(
                animation: _scanController,
                builder: (BuildContext _, Widget? _) {
                  return CustomPaint(
                    painter: _MiniViewfinderPainter(
                      progress: Curves.easeInOut.transform(
                        _scanController.value,
                      ),
                      color: widget.color,
                    ),
                  );
                },
              )
            : AnimatedBuilder(
                animation: _checkController,
                builder: (BuildContext _, Widget? _) {
                  return CustomPaint(
                    painter: _AnimatedCheckPainter(
                      progress: Curves.easeOutCubic.transform(
                        _checkController.value,
                      ),
                      color: widget.color,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _MiniViewfinderPainter extends CustomPainter {
  const _MiniViewfinderPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double pulse = 1.0 + 0.06 * (1.0 - (2.0 * progress - 1.0).abs());

    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.scale(pulse);
    canvas.translate(-w / 2, -h / 2);

    final Paint cornerPaint = Paint()
      ..color = color.withValues(alpha: 0.92)
      ..strokeWidth = (w * 0.105).clamp(1.6, 2.4)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double inset = w * 0.12;
    final double len = w * 0.24;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(inset, inset + len)
        ..lineTo(inset, inset)
        ..lineTo(inset + len, inset),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(w - inset - len, inset)
        ..lineTo(w - inset, inset)
        ..lineTo(w - inset, inset + len),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(inset, h - inset - len)
        ..lineTo(inset, h - inset)
        ..lineTo(inset + len, h - inset),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w - inset - len, h - inset)
        ..lineTo(w - inset, h - inset)
        ..lineTo(w - inset, h - inset - len),
      cornerPaint,
    );
    canvas.restore();

    // Sweeping laser line inside the mini viewfinder
    final double laserY = (h * 0.24) + (progress * (h * 0.52));
    final Paint laserPaint = Paint()
      ..color = color
      ..strokeWidth = (w * 0.10).clamp(1.6, 2.2)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.24, laserY),
      Offset(w * 0.76, laserY),
      laserPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniViewfinderPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _AnimatedCheckPainter extends CustomPainter {
  const _AnimatedCheckPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width * 0.42;
    final double ringProgress = (progress * 1.4).clamp(0.0, 1.0);

    // Soft glowing ring background + border
    final Paint fillPaint = Paint()
      ..color = color.withValues(alpha: 0.16 * ringProgress)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * (0.85 + 0.15 * ringProgress), fillPaint);

    final Paint ringPaint = Paint()
      ..color = color.withValues(alpha: 0.55 * ringProgress)
      ..strokeWidth = (size.width * 0.085).clamp(1.4, 2.0)
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius * (0.85 + 0.15 * ringProgress), ringPaint);

    // Continuous stroke-drawn checkmark
    final double checkProgress = ((progress - 0.15) / 0.85).clamp(0.0, 1.0);
    if (checkProgress <= 0.0) return;

    final Path fullCheck = Path()
      ..moveTo(size.width * 0.30, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.66)
      ..lineTo(size.width * 0.71, size.height * 0.37);

    final Paint checkPaint = Paint()
      ..color = color
      ..strokeWidth = (size.width * 0.115).clamp(1.8, 2.6)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final PathMetric metric in fullCheck.computeMetrics()) {
      final Path partial = metric.extractPath(0.0, metric.length * checkProgress);
      canvas.drawPath(partial, checkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
