import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Drives silky-smooth, zero-jank 60/120fps native color interpolation
/// when switching between Dark, Light, and System themes.
class ThemeTransitionHost extends StatefulWidget {
  const ThemeTransitionHost({
    required this.child,
    super.key,
  });

  final Widget child;

  static bool _isTransitioning = false;

  /// True while a smooth theme morph is actively running.
  static bool get isTransitioning => _isTransitioning;

  static ThemeTransitionHostState? of(BuildContext context) {
    return context.findAncestorStateOfType<ThemeTransitionHostState>();
  }

  /// Subscribes the calling widget to smooth per-frame color morphing ticks.
  static double watch(BuildContext context) {
    final _ThemeProgressScope? scope =
        context.dependOnInheritedWidgetOfExactType<_ThemeProgressScope>();
    return scope?.notifier?.value ?? AppColors.lightProgress;
  }

  @override
  State<ThemeTransitionHost> createState() => ThemeTransitionHostState();
}

class ThemeTransitionHostState extends State<ThemeTransitionHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: AppColors.lightProgress,
      duration: const Duration(milliseconds: 300),
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _curved.addListener(_onTick);
    _controller.addStatusListener(_onStatus);
  }

  void _onTick() {
    AppColors.lightProgress = _curved.value;
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      ThemeTransitionHost._isTransitioning = false;
    }
  }

  @override
  void dispose() {
    ThemeTransitionHost._isTransitioning = false;
    _curved.removeListener(_onTick);
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  /// Smoothly morphs all [AppColors] and [ThemeData] tokens to [targetIsLight]
  /// in sync with [MaterialApp.themeAnimationDuration], with zero GPU readback.
  void switchTheme({
    required bool targetIsLight,
    required VoidCallback onSwitch,
  }) {
    HapticFeedback.selectionClick();

    final double target = targetIsLight ? 1.0 : 0.0;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (reduceMotion || (_controller.value - target).abs() < 0.001) {
      ThemeTransitionHost._isTransitioning = false;
      _controller.value = target;
      AppColors.lightProgress = target;
      onSwitch();
      return;
    }

    ThemeTransitionHost._isTransitioning = true;
    onSwitch();
    _controller.animateTo(target);
  }

  @override
  Widget build(BuildContext context) {
    return _ThemeProgressScope(
      notifier: _curved,
      child: widget.child,
    );
  }
}

class _ThemeProgressScope extends InheritedNotifier<Animation<double>> {
  const _ThemeProgressScope({
    required super.notifier,
    required super.child,
  });
}
