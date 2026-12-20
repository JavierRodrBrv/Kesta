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

/// Synchronized shimmer scope backed by a single test-safe [AnimationController].
/// Wraps its subtree in a [RepaintBoundary] and exposes the current horizontal
/// shimmer slide offset to descendant [KestaSkeletonBox] widgets.
class KestaShimmerScope extends StatefulWidget {
  const KestaShimmerScope({required this.child, super.key});

  final Widget child;

  @override
  State<KestaShimmerScope> createState() => _KestaShimmerScopeState();
}

class _KestaShimmerScopeState extends State<KestaShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    if (!_isFlutterTest) {
      _controller.repeat();
    } else {
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (BuildContext context, Widget? child) {
          final double slide = (_controller.value * 2.4) - 1.2;
          return _KestaShimmerData(
            slide: slide,
            child: child!,
          );
        },
      ),
    );
  }
}

class _KestaShimmerData extends InheritedWidget {
  const _KestaShimmerData({
    required this.slide,
    required super.child,
  });

  final double slide;

  static _KestaShimmerData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_KestaShimmerData>();

  static double slideOf(BuildContext context) => maybeOf(context)?.slide ?? 0.0;

  @override
  bool updateShouldNotify(covariant _KestaShimmerData oldWidget) =>
      oldWidget.slide != slide;
}

class _EnsureShimmerScope extends StatelessWidget {
  const _EnsureShimmerScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (_KestaShimmerData.maybeOf(context) != null) {
      return child;
    }
    return KestaShimmerScope(child: child);
  }
}

/// Reusable shimmer placeholder box synchronized with the nearest
/// [KestaShimmerScope] and reactive to Kesta theme transitions.
class KestaSkeletonBox extends StatelessWidget {
  const KestaSkeletonBox({
    this.width,
    required this.height,
    this.radius = AppTokens.borderPill,
    super.key,
  });

  final double? width;
  final double height;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final double slide = _KestaShimmerData.slideOf(context);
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

/// Home Header Skeleton: total spent overview banner + 4 category filter pills.
class HomeHeaderSkeleton extends StatelessWidget {
  const HomeHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    const List<double> pillWidths = <double>[72, 98, 86, 92];

    return _EnsureShimmerScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppTokens.space16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppTokens.borderLg,
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      KestaSkeletonBox(width: 92, height: 10),
                      SizedBox(height: AppTokens.space8),
                      KestaSkeletonBox(width: 132, height: 22),
                    ],
                  ),
                ),
                SizedBox(width: AppTokens.space12),
                KestaSkeletonBox(
                  width: 84,
                  height: 28,
                  radius: AppTokens.borderPill,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pillWidths.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppTokens.space8),
              itemBuilder: (BuildContext _, int index) => Container(
                width: pillWidths[index],
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space12,
                  vertical: AppTokens.space8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppTokens.borderPill,
                  border: Border.all(color: AppColors.border),
                ),
                alignment: Alignment.center,
                child: KestaSkeletonBox(
                  width: pillWidths[index] - 24,
                  height: 10,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space16),
        ],
      ),
    );
  }
}

/// Option D — Home Receipt Skeleton Shimmer List.
/// Mirrors the real `ReceiptSummaryCard` geometry using Kesta surface/border
/// tokens and a smooth synchronized shimmer wave.
class ReceiptSkeletonList extends StatelessWidget {
  const ReceiptSkeletonList({this.itemCount = 5, super.key});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return _EnsureShimmerScope(
      child: Column(
        children: List<Widget>.generate(itemCount, (int index) {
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
                  const KestaSkeletonBox(
                    width: 44,
                    height: 44,
                    radius: AppTokens.borderMd,
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        KestaSkeletonBox(
                          width: index.isEven ? 140 : 116,
                          height: 13,
                        ),
                        const SizedBox(height: AppTokens.space8),
                        KestaSkeletonBox(
                          width: index.isEven ? 96 : 110,
                          height: 10,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      KestaSkeletonBox(width: 58, height: 14),
                      SizedBox(height: AppTokens.space8),
                      KestaSkeletonBox(width: 42, height: 10),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Budgets Skeleton List mirroring S09 budget cards with icon, title,
/// spent/limit subtitle, and progress bar.
class BudgetSkeletonList extends StatelessWidget {
  const BudgetSkeletonList({this.itemCount = 5, super.key});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return _EnsureShimmerScope(
      child: Column(
        children: List<Widget>.generate(itemCount, (int index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == itemCount - 1 ? 0 : AppTokens.space16,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppTokens.space20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppTokens.borderLg,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const KestaSkeletonBox(
                        width: 34,
                        height: 34,
                        radius: AppTokens.borderSm,
                      ),
                      const SizedBox(width: AppTokens.space12),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: KestaSkeletonBox(
                            width: index.isEven ? 130 : 108,
                            height: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.space12),
                      const KestaSkeletonBox(
                        width: 28,
                        height: 28,
                        radius: AppTokens.borderSm,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      KestaSkeletonBox(
                        width: index.isEven ? 156 : 138,
                        height: 11,
                      ),
                      const KestaSkeletonBox(width: 34, height: 11),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space12),
                  const KestaSkeletonBox(
                    width: double.infinity,
                    height: 8,
                    radius: AppTokens.borderPill,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Recurring Expenses Skeleton List mirroring S12 fixed monthly summary card
/// and recurring series rows with icon, labels, amount, and switch pill.
class RecurringSkeletonList extends StatelessWidget {
  const RecurringSkeletonList({this.itemCount = 4, super.key});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return _EnsureShimmerScope(
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppTokens.space20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppTokens.borderLg,
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Row(
                    children: <Widget>[
                      KestaSkeletonBox(
                        width: 42,
                        height: 42,
                        radius: AppTokens.borderMd,
                      ),
                      SizedBox(width: AppTokens.space12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            KestaSkeletonBox(width: 118, height: 10),
                            SizedBox(height: AppTokens.space8),
                            KestaSkeletonBox(width: 92, height: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: AppTokens.space8),
                KestaSkeletonBox(width: 72, height: 24),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          ...List<Widget>.generate(itemCount, (int index) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == itemCount - 1 ? 0 : AppTokens.space12,
              ),
              child: Container(
                padding: const EdgeInsets.all(AppTokens.space16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppTokens.borderLg,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const KestaSkeletonBox(
                          width: 38,
                          height: 38,
                          radius: AppTokens.borderMd,
                        ),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              KestaSkeletonBox(
                                width: index.isEven ? 132 : 112,
                                height: 13,
                              ),
                              const SizedBox(height: AppTokens.space8),
                              KestaSkeletonBox(
                                width: index.isEven ? 104 : 88,
                                height: 10,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppTokens.space12),
                        const KestaSkeletonBox(width: 60, height: 14),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        KestaSkeletonBox(width: 82, height: 22),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            KestaSkeletonBox(
                              width: 24,
                              height: 24,
                              radius: AppTokens.borderSm,
                            ),
                            SizedBox(width: AppTokens.space12),
                            KestaSkeletonBox(
                              width: 44,
                              height: 24,
                              radius: AppTokens.borderPill,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Analytics Skeleton View mirroring S07 3-column KPI card, featured stores
/// card, and 4-bar category breakdown card.
class AnalyticsSkeletonView extends StatelessWidget {
  const AnalyticsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    const List<double> barFractions = <double>[0.85, 0.62, 0.44, 0.28];

    return _EnsureShimmerScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppTokens.space20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppTokens.borderLg,
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      KestaSkeletonBox(width: 52, height: 10),
                      SizedBox(height: AppTokens.space8),
                      KestaSkeletonBox(width: 44, height: 18),
                    ],
                  ),
                ),
                SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      KestaSkeletonBox(width: 60, height: 10),
                      SizedBox(height: AppTokens.space8),
                      KestaSkeletonBox(width: 74, height: 18),
                    ],
                  ),
                ),
                SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      KestaSkeletonBox(width: 56, height: 10),
                      SizedBox(height: AppTokens.space8),
                      KestaSkeletonBox(width: 64, height: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space24),
          const KestaSkeletonBox(width: 148, height: 14),
          const SizedBox(height: AppTokens.space12),
          Container(
            padding: const EdgeInsets.all(AppTokens.space20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppTokens.borderLg,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: <Widget>[
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          KestaSkeletonBox(width: 84, height: 10),
                          SizedBox(height: AppTokens.space8),
                          KestaSkeletonBox(width: 132, height: 14),
                        ],
                      ),
                    ),
                    SizedBox(width: AppTokens.space8),
                    KestaSkeletonBox(width: 68, height: 24),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppTokens.space16,
                  ),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          KestaSkeletonBox(width: 96, height: 10),
                          SizedBox(height: AppTokens.space8),
                          KestaSkeletonBox(width: 120, height: 14),
                        ],
                      ),
                    ),
                    SizedBox(width: AppTokens.space8),
                    KestaSkeletonBox(width: 64, height: 16),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space24),
          const KestaSkeletonBox(width: 136, height: 14),
          const SizedBox(height: AppTokens.space12),
          Container(
            padding: const EdgeInsets.all(AppTokens.space20),
            margin: const EdgeInsets.only(bottom: 120),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppTokens.borderLg,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: List<Widget>.generate(barFractions.length, (int index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == barFractions.length - 1
                        ? 0
                        : AppTokens.space16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          KestaSkeletonBox(
                            width: index.isEven ? 112 : 94,
                            height: 12,
                          ),
                          const KestaSkeletonBox(width: 56, height: 12),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space8),
                      FractionallySizedBox(
                        widthFactor: barFractions[index],
                        child: const KestaSkeletonBox(
                          width: double.infinity,
                          height: 7,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Price History Skeleton View mirroring S08 product header, 3 KPI metrics,
/// and 4 store price rows inside a Sliver-based [CustomScrollView].
class PriceHistorySkeletonView extends StatelessWidget {
  const PriceHistorySkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return _EnsureShimmerScope(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppTokens.maxContentWidth,
          ),
          child: CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.all(AppTokens.space20),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppTokens.borderLg,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const KestaSkeletonBox(width: 184, height: 18),
                        const SizedBox(height: AppTokens.space16),
                        const Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  KestaSkeletonBox(width: 48, height: 10),
                                  SizedBox(height: AppTokens.space8),
                                  KestaSkeletonBox(width: 64, height: 16),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  KestaSkeletonBox(width: 48, height: 10),
                                  SizedBox(height: AppTokens.space8),
                                  KestaSkeletonBox(width: 64, height: 16),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  KestaSkeletonBox(width: 48, height: 10),
                                  SizedBox(height: AppTokens.space8),
                                  KestaSkeletonBox(width: 64, height: 16),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: AppTokens.space32,
                          color: AppColors.border,
                        ),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  KestaSkeletonBox(width: 140, height: 12),
                                  SizedBox(height: AppTokens.space8),
                                  KestaSkeletonBox(width: 180, height: 10),
                                ],
                              ),
                            ),
                            SizedBox(width: AppTokens.space12),
                            KestaSkeletonBox(width: 44, height: 24),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: AppTokens.space20),
                sliver: SliverToBoxAdapter(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: KestaSkeletonBox(width: 132, height: 14),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(AppTokens.space20),
                sliver: SliverList.separated(
                  itemCount: 4,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.space12),
                  itemBuilder: (BuildContext _, int index) => Container(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppTokens.borderMd,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              KestaSkeletonBox(
                                width: index.isEven ? 136 : 112,
                                height: 14,
                              ),
                              const SizedBox(height: AppTokens.space8),
                              const KestaSkeletonBox(width: 78, height: 10),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppTokens.space12),
                        const KestaSkeletonBox(width: 58, height: 15),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Expanded shimmer placeholder with subtle receipt icon for network images.
class ImageShimmerPlaceholder extends StatelessWidget {
  const ImageShimmerPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return _EnsureShimmerScope(
      child: Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: <Widget>[
          const KestaSkeletonBox(
            width: double.infinity,
            height: double.infinity,
            radius: BorderRadius.zero,
          ),
          Center(
            child: Icon(
              Icons.receipt_long_rounded,
              size: 40,
              color: AppColors.textMuted.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }
}
