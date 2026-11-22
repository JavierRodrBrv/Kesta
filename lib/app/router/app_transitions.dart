import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_tokens.dart';

/// Centralized Material 3 / fintech screen transitions for Kesta.
/// Uses tokens from [AppTokens] and respects OS reduced-motion preferences.
abstract final class AppPageTransitions {
  static bool _shouldReduceMotion(BuildContext context) {
    final MediaQueryData? mediaQuery = MediaQuery.maybeOf(context);
    return (mediaQuery?.disableAnimations ?? false) ||
        (mediaQuery?.accessibleNavigation ?? false);
  }

  /// Fade Through (fade + subtle micro-scale) for top-level dock destinations.
  static CustomTransitionPage<void> fadeThrough({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: AppTokens.motionBase,
      reverseTransitionDuration: AppTokens.motionFast,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        if (_shouldReduceMotion(context)) {
          return FadeTransition(opacity: animation, child: child);
        }

        final CurvedAnimation curved = CurvedAnimation(
          parent: animation,
          curve: AppTokens.motionCurve,
          reverseCurve: Curves.easeInCubic,
        );

        final Animation<double> scale = Tween<double>(
          begin: 0.985,
          end: 1.0,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: scale,
            child: child,
          ),
        );
      },
    );
  }

  /// Subtle upward slide + fade with gentle depth scaling for detail screens.
  static CustomTransitionPage<void> drillDown({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: AppTokens.motionBase,
      reverseTransitionDuration: AppTokens.motionBase,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        if (_shouldReduceMotion(context)) {
          return FadeTransition(opacity: animation, child: child);
        }

        final CurvedAnimation primaryCurve = CurvedAnimation(
          parent: animation,
          curve: AppTokens.motionCurve,
          reverseCurve: Curves.easeInCubic,
        );

        final CurvedAnimation secondaryCurve = CurvedAnimation(
          parent: secondaryAnimation,
          curve: AppTokens.motionCurve,
        );

        final Animation<Offset> slideIn = Tween<Offset>(
          begin: const Offset(0.0, 0.04),
          end: Offset.zero,
        ).animate(primaryCurve);

        final Animation<double> scaleOut = Tween<double>(
          begin: 1.0,
          end: 0.98,
        ).animate(secondaryCurve);

        return ScaleTransition(
          scale: scaleOut,
          child: SlideTransition(
            position: slideIn,
            child: FadeTransition(
              opacity: primaryCurve,
              child: child,
            ),
          ),
        );
      },
    );
  }

  /// Horizontal Shared Axis for sequential step flows (e.g., Scanner -> Review).
  static CustomTransitionPage<void> sharedAxisHorizontal({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: AppTokens.motionBase,
      reverseTransitionDuration: AppTokens.motionBase,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        if (_shouldReduceMotion(context)) {
          return FadeTransition(opacity: animation, child: child);
        }

        final CurvedAnimation primaryCurve = CurvedAnimation(
          parent: animation,
          curve: AppTokens.motionCurve,
          reverseCurve: Curves.easeInCubic,
        );

        final CurvedAnimation secondaryCurve = CurvedAnimation(
          parent: secondaryAnimation,
          curve: AppTokens.motionCurve,
        );

        final Animation<Offset> slideIn = Tween<Offset>(
          begin: const Offset(0.08, 0.0),
          end: Offset.zero,
        ).animate(primaryCurve);

        final Animation<Offset> slideOut = Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.04, 0.0),
        ).animate(secondaryCurve);

        return SlideTransition(
          position: slideOut,
          child: SlideTransition(
            position: slideIn,
            child: FadeTransition(
              opacity: primaryCurve,
              child: child,
            ),
          ),
        );
      },
    );
  }

  /// Vertical slide-up + fade for task-oriented modal screens (Scanner, Search).
  static CustomTransitionPage<void> modalSlideUp({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: AppTokens.motionBase,
      reverseTransitionDuration: AppTokens.motionBase,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        if (_shouldReduceMotion(context)) {
          return FadeTransition(opacity: animation, child: child);
        }

        final CurvedAnimation curved = CurvedAnimation(
          parent: animation,
          curve: AppTokens.motionCurve,
          reverseCurve: Curves.easeInCubic,
        );

        final Animation<Offset> slideIn = Tween<Offset>(
          begin: const Offset(0.0, 0.14),
          end: Offset.zero,
        ).animate(curved);

        return SlideTransition(
          position: slideIn,
          child: FadeTransition(
            opacity: curved,
            child: child,
          ),
        );
      },
    );
  }

  /// Clean fade transition for authentication / security flows.
  static CustomTransitionPage<void> fade({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: AppTokens.motionBase,
      reverseTransitionDuration: AppTokens.motionFast,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        final CurvedAnimation curved = CurvedAnimation(
          parent: animation,
          curve: AppTokens.motionCurve,
        );
        return FadeTransition(opacity: curved, child: child);
      },
    );
  }
}
