import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Tactile micro-press wrapper that adds physical springiness and optional
/// subtle haptic feedback without interfering with [InkWell] or scrolling.
class TactilePress extends StatefulWidget {
  const TactilePress({
    required this.child,
    this.pressedScale = 0.97,
    this.enableHaptics = true,
    this.heavyHaptic = false,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final double pressedScale;
  final bool enableHaptics;
  final bool heavyHaptic;
  final bool enabled;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _isPressed == value) return;
    setState(() => _isPressed = value);
    if (value && widget.enableHaptics) {
      if (widget.heavyHaptic) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion || !widget.enabled) {
      return widget.child;
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _isPressed ? widget.pressedScale : 1.0,
        duration: _isPressed
            ? const Duration(milliseconds: 90)
            : AppTokens.motionBase,
        curve: _isPressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Cascading entrance animation for list items and dashboard cards.
/// Uses a finite one-shot animation so tests and `pumpAndSettle` complete cleanly.
class StaggeredReveal extends StatefulWidget {
  const StaggeredReveal({
    required this.child,
    this.index = 0,
    this.verticalOffset = 14.0,
    super.key,
  });

  final Widget child;
  final int index;
  final double verticalOffset;

  @override
  State<StaggeredReveal> createState() => _StaggeredRevealState();
}

class _StaggeredRevealState extends State<StaggeredReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    final int cappedIndex = widget.index.clamp(0, 8);
    final int delayMs = cappedIndex * 45;
    final int totalMs = 340 + delayMs;

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );

    final double startFraction = delayMs / totalMs;
    final CurvedAnimation curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(startFraction, 1.0, curve: AppTokens.motionCurve),
    );

    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: Offset(0, widget.verticalOffset),
      end: Offset.zero,
    ).animate(curved);
    _scale = Tween<double>(begin: 0.975, end: 1.0).animate(curved);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: _slide.value,
            child: Transform.scale(
              scale: _scale.value,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Smooth vertical roll + fade transition whenever a metric or title changes.
class AnimatedMetricText extends StatelessWidget {
  const AnimatedMetricText(
    this.text, {
    required this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
    super.key,
  });

  final String text;
  final TextStyle style;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      );
    }

    return AnimatedSwitcher(
      duration: AppTokens.motionBase,
      switchInCurve: AppTokens.motionCurve,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (Widget child, Animation<double> animation) {
        final Animation<Offset> slide = Tween<Offset>(
          begin: const Offset(0, 0.28),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: Text(
        text,
        key: ValueKey<String>(text),
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      ),
    );
  }
}

/// Fluid animated progress bar with subtle accent glow and smooth value morphing.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    required this.value,
    required this.color,
    this.height = 8,
    super.key,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final double clamped = value.clamp(0.0, 1.0);
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: AppTokens.borderPill,
      ),
      clipBehavior: Clip.antiAlias,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: clamped),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 520),
        curve: AppTokens.motionCurve,
        builder: (BuildContext context, double animatedValue, Widget? _) {
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: animatedValue,
              child: AnimatedContainer(
                duration: AppTokens.motionBase,
                curve: AppTokens.motionCurve,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: AppTokens.borderPill,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
