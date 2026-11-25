import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/kesta_categories.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../bloc/tickets_cubit.dart';

/// S11 — Full-Screen Animated Mini-Video Onboarding Tutorial.
/// Reused for first-time post-login onboarding (finishes to `/`)
/// and from Settings (`fromSettings: true`, pops back to Settings).
class OnboardingTutorialScreen extends StatefulWidget {
  const OnboardingTutorialScreen({
    this.fromSettings = false,
    super.key,
  });

  final bool fromSettings;

  @override
  State<OnboardingTutorialScreen> createState() =>
      _OnboardingTutorialScreenState();
}

class _OnboardingTutorialScreenState extends State<OnboardingTutorialScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _laserController;
  Timer? _sceneTimer;

  int _currentSlide = 0;
  int _sceneIndex = 0;
  bool _isPlaying = true;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (!_isFlutterTest) {
      _laserController.repeat(reverse: true);
      _startSceneLoop();
    }
  }

  void _startSceneLoop() {
    _sceneTimer?.cancel();
    _sceneTimer = Timer.periodic(const Duration(milliseconds: 1900), (_) {
      if (!mounted || !_isPlaying) return;
      setState(() => _sceneIndex = (_sceneIndex + 1) % 3);
    });
  }

  @override
  void dispose() {
    _sceneTimer?.cancel();
    _laserController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishTutorial() async {
    await context.read<TicketsCubit>().markOnboardingCompleted();
    if (!mounted) return;
    if (widget.fromSettings) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    } else {
      context.go('/');
    }
  }

  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying && !_isFlutterTest) {
        _laserController.repeat(reverse: true);
      } else {
        _laserController.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;

    final List<_SlideMeta> slides = <_SlideMeta>[
      _SlideMeta(
        tag: l10n.tutorialStep1Tag,
        title: l10n.onboardingSlide1Title,
        desc: l10n.onboardingSlide1Desc,
        sceneLabels: <String>[
          l10n.onboardingSlide1Scene1,
          l10n.onboardingSlide1Scene2,
          l10n.onboardingSlide1Scene3,
        ],
      ),
      _SlideMeta(
        tag: l10n.tutorialStep2Tag,
        title: l10n.onboardingSlide2Title,
        desc: l10n.onboardingSlide2Desc,
        sceneLabels: <String>[
          l10n.onboardingSlide2Scene1,
          l10n.onboardingSlide2Scene2,
          l10n.onboardingSlide2Scene3,
        ],
      ),
      _SlideMeta(
        tag: l10n.tutorialStep3Tag,
        title: l10n.onboardingSlide3Title,
        desc: l10n.onboardingSlide3Desc,
        sceneLabels: <String>[
          l10n.onboardingSlide3Scene1,
          l10n.onboardingSlide3Scene2,
          l10n.onboardingSlide3Scene3,
        ],
      ),
      _SlideMeta(
        tag: l10n.tutorialStep4Tag,
        title: l10n.onboardingSlide4Title,
        desc: l10n.onboardingSlide4Desc,
        sceneLabels: <String>[
          l10n.onboardingSlide4Scene1,
          l10n.onboardingSlide4Scene2,
          l10n.onboardingSlide4Scene3,
        ],
      ),
    ];

    final bool isLast = _currentSlide == slides.length - 1;
    final _SlideMeta activeSlide = slides[_currentSlide];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space20,
                AppTokens.space12,
                AppTokens.space20,
                AppTokens.space24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Top Bar: Step pill + Skip / Close
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: AppTokens.borderPill,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          activeSlide.tag,
                          style: AppTextStyles.xs.copyWith(
                            color: AppColors.accentText,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _finishTutorial,
                        child: Text(
                          widget.fromSettings
                              ? l10n.actionClose
                              : l10n.onboardingSkip,
                          style: AppTextStyles.smMedium.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space16),

                  // Swipeable 4-slide PageView
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: slides.length,
                      onPageChanged: (int index) {
                        setState(() {
                          _currentSlide = index;
                          _sceneIndex = 0;
                        });
                      },
                      itemBuilder: (BuildContext context, int index) {
                        final _SlideMeta meta = slides[index];
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            // Mini-Video Theater Box
                            GestureDetector(
                              onTap: _togglePlay,
                              child: Container(
                                height: 248,
                                width: double.infinity,
                                padding: const EdgeInsets.all(AppTokens.space16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: AppTokens.borderXl,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  children: <Widget>[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: <Widget>[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppTokens.space8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceElevated,
                                            borderRadius: AppTokens.borderPill,
                                          ),
                                          child: Text(
                                            meta.sceneLabels[_sceneIndex],
                                            style: AppTextStyles.xs.copyWith(
                                              color: AppColors.accentText,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            Icon(
                                              _isPlaying
                                                  ? Icons.pause_circle_outline_rounded
                                                  : Icons.play_circle_outline_rounded,
                                              size: 16,
                                              color: AppColors.textMuted,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'DEMO',
                                              style: AppTextStyles.xs.copyWith(
                                                color: AppColors.textMuted,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Expanded(
                                      child: Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 350,
                                            ),
                                            child: KeyedSubtree(
                                              key: ValueKey<String>(
                                                's${index}_f$_sceneIndex',
                                              ),
                                              child: _buildStoryboardScene(
                                                slide: index,
                                                frame: _sceneIndex,
                                                l10n: l10n,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // 3-segment video progress bar
                                    Row(
                                      children: List<Widget>.generate(3, (int i) {
                                        final bool active = i <= _sceneIndex;
                                        return Expanded(
                                          child: Container(
                                            height: 4,
                                            margin: EdgeInsets.only(
                                              right: i < 2 ? 6 : 0,
                                            ),
                                            decoration: BoxDecoration(
                                              color: active
                                                  ? AppColors.accentText
                                                  : AppColors.border,
                                              borderRadius: AppTokens.borderPill,
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTokens.space24),
                            Text(
                              meta.title,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.lg,
                            ),
                            const SizedBox(height: AppTokens.space8),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space8,
                              ),
                              child: Text(
                                meta.desc,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.sm.copyWith(
                                  color: AppColors.textMuted,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: AppTokens.space16),

                  // Page indicator dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(slides.length, (int i) {
                      final bool selected = i == _currentSlide;
                      return GestureDetector(
                        onTap: () {
                          _pageController.animateToPage(
                            i,
                            duration: AppTokens.motionBase,
                            curve: AppTokens.motionCurve,
                          );
                        },
                        child: AnimatedContainer(
                          duration: AppTokens.motionBase,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: selected ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.accentText
                                : AppColors.border,
                            borderRadius: AppTokens.borderPill,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppTokens.space20),

                  // Navigation buttons
                  Row(
                    children: <Widget>[
                      if (_currentSlide > 0) ...<Widget>[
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
                              duration: AppTokens.motionBase,
                              curve: AppTokens.motionCurve,
                            );
                          },
                          child: Text(l10n.actionPrevious),
                        ),
                        const SizedBox(width: AppTokens.space12),
                      ],
                      Expanded(
                        child: PrimaryGradientButton(
                          label: isLast
                              ? (widget.fromSettings
                                  ? l10n.onboardingGotIt
                                  : l10n.onboardingGetStarted)
                              : l10n.actionNext,
                          icon: isLast
                              ? Icons.check_circle_outline_rounded
                              : Icons.arrow_forward_rounded,
                          onPressed: () {
                            if (isLast) {
                              _finishTutorial();
                            } else {
                              _pageController.nextPage(
                                duration: AppTokens.motionBase,
                                curve: AppTokens.motionCurve,
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoryboardScene({
    required int slide,
    required int frame,
    required AppLocalizations l10n,
  }) {
    switch (slide) {
      case 0:
        return _buildScanSlide(frame, l10n);
      case 1:
        return _buildCategoriesSlide(frame, l10n);
      case 2:
        return _buildPriceCompareSlide(frame, l10n);
      default:
        return _buildBudgetsCsvSlide(frame, l10n);
    }
  }

  Widget _buildScanSlide(int frame, AppLocalizations l10n) {
    if (frame == 0) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 210,
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: AppTokens.borderPill,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Icon(Icons.home_rounded, color: AppColors.textMuted),
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.document_scanner_rounded,
                        color: AppColors.onAccent,
                        size: 22,
                      ),
                    ),
                    Positioned(
                      right: -8,
                      bottom: -8,
                      child: Icon(
                        Icons.touch_app_rounded,
                        color: AppColors.accentText,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                Icon(Icons.bar_chart_rounded, color: AppColors.textMuted),
              ],
            ),
          ),
        ],
      );
    }
    if (frame == 1) {
      return AnimatedBuilder(
        animation: _laserController,
        builder: (BuildContext _, Widget? child) {
          return Stack(
            alignment: Alignment.topCenter,
            children: <Widget>[
              child!,
              Positioned(
                top: 10 + (_laserController.value * 95),
                left: 0,
                right: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.accentText,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.accentText.withValues(alpha: 0.7),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        child: Container(
          width: 220,
          padding: const EdgeInsets.all(AppTokens.space12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: AppTokens.borderMd,
            border: Border.all(color: AppColors.accentText, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('GRUPO DIA', style: AppTextStyles.xs.copyWith(fontWeight: FontWeight.w700)),
                  Text('13,51 €', style: AppTextStyles.xs.copyWith(color: AppColors.accentText, fontWeight: FontWeight.w700)),
                ],
              ),
              Divider(height: 12, color: AppColors.border),
              _miniRow('BANANA 1,635 kg', '1,88 €'),
              const SizedBox(height: 4),
              _miniRow('LECHE PULEVA 1L', '1,15 €'),
              const SizedBox(height: 4),
              _miniRow('PAN MOLDE INT.', '1,35 €'),
            ],
          ),
        ),
      );
    }
    final KestaCategoryMeta superCat = kestaCategoryBySlug('supermarket');
    return Container(
      width: 245,
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: AppTokens.borderMd,
        border: Border.all(color: AppColors.accentText, width: 1.5),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: superCat.badgeColor.withValues(alpha: 0.16),
              borderRadius: AppTokens.borderSm,
            ),
            child: Icon(superCat.icon, color: superCat.badgeColor, size: 20),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('GRUPO DIA', style: AppTextStyles.smMedium),
                Text(
                  '${l10n.catSupermarket} · 1,15 €/kg',
                  style: AppTextStyles.xs,
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '13,51 €',
                style: AppTextStyles.smMedium.copyWith(
                  color: AppColors.accentText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesSlide(int frame, AppLocalizations l10n) {
    final List<({String slug, String store, String amount})> demos =
        <({String slug, String store, String amount})>[
      (slug: 'fuel', store: 'Repsol', amount: '47,00 €'),
      (slug: 'supermarket', store: 'GRUPO DIA', amount: '13,51 €'),
      (slug: 'services', store: 'Endesa', amount: '54,20 €'),
    ];
    final ({String slug, String store, String amount}) cur = demos[frame];
    final KestaCategoryMeta curMeta = kestaCategoryBySlug(cur.slug);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: List<Widget>.generate(demos.length, (int idx) {
            final KestaCategoryMeta m = kestaCategoryBySlug(demos[idx].slug);
            final bool selected = idx == frame;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: selected ? m.badgeColor : AppColors.bg,
                borderRadius: AppTokens.borderPill,
                border: Border.all(
                  color: selected ? m.badgeColor : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    m.icon,
                    size: 14,
                    color: selected ? Colors.white : AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    localizedShortCategoryLabel(demos[idx].slug, l10n),
                    style: AppTextStyles.xs.copyWith(
                      color: selected ? Colors.white : AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: AppTokens.space12),
        Container(
          width: 245,
          padding: const EdgeInsets.all(AppTokens.space12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: AppTokens.borderMd,
            border: Border.all(color: curMeta.badgeColor),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: curMeta.badgeColor.withValues(alpha: 0.16),
                  borderRadius: AppTokens.borderSm,
                ),
                child: Icon(curMeta.icon, color: curMeta.badgeColor, size: 18),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(cur.store, style: AppTextStyles.smMedium),
                    Text(
                      localizedCategoryLabel(cur.slug, l10n),
                      style: AppTextStyles.xs,
                    ),
                  ],
                ),
              ),
              Text(
                cur.amount,
                style: AppTextStyles.smMedium.copyWith(
                  color: AppColors.accentText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriceCompareSlide(int frame, AppLocalizations l10n) {
    if (frame == 0) {
      return Container(
        width: 245,
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: AppTokens.borderMd,
          border: Border.all(color: AppColors.accentText, width: 1.5),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('BANANA (1,635 kg)', style: AppTextStyles.smMedium),
                  Text('1,15 €/kg · GRUPO DIA', style: AppTextStyles.xs),
                ],
              ),
            ),
            Text(
              '1,88 €',
              style: AppTextStyles.smMedium.copyWith(
                color: AppColors.accentText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.touch_app_rounded, color: AppColors.accentText, size: 20),
          ],
        ),
      );
    }

    return Container(
      width: 255,
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: AppTokens.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('BANANA · €/kg', style: AppTextStyles.xs.copyWith(fontWeight: FontWeight.w700)),
              if (frame == 2)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.16),
                    borderRadius: AppTokens.borderPill,
                  ),
                  child: Text(
                    '-11% DIA',
                    style: AppTextStyles.xs.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: CustomPaint(
              painter: _MiniSparklinePainter(
                lineColor: AppColors.accentText,
                pointColor: AppColors.success,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('Mercadona 1,29€', style: AppTextStyles.xs),
              Text('Lidl 1,19€', style: AppTextStyles.xs),
              Text(
                'DIA 1,15€',
                style: AppTextStyles.xs.copyWith(
                  color: AppColors.accentText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetsCsvSlide(int frame, AppLocalizations l10n) {
    if (frame == 0) {
      return Container(
        width: 250,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space12,
        ),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: AppTokens.borderMd,
          border: Border.all(color: AppColors.accentText, width: 1.5),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.reviewDeductibleTitle,
                style: AppTextStyles.xs.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.toggle_on_rounded, color: AppColors.accentText, size: 36),
          ],
        ),
      );
    }
    if (frame == 1) {
      return Container(
        width: 250,
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: AppTokens.borderMd,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(l10n.catSupermarket, style: AppTextStyles.xs.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  '165€ / 260€',
                  style: AppTextStyles.xs.copyWith(
                    color: AppColors.accentText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: AppTokens.borderPill,
              child: LinearProgressIndicator(
                value: 0.64,
                minHeight: 8,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.success),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.budgetsOnTrack,
              style: AppTextStyles.xs.copyWith(color: AppColors.success),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space20,
        vertical: AppTokens.space16,
      ),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: AppTokens.borderLg,
        border: Border.all(color: AppColors.accentText, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.table_chart_rounded, color: AppColors.accentText, size: 30),
          const SizedBox(width: AppTokens.space12),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Kesta_IVA.csv', style: AppTextStyles.smMedium),
              Text(
                l10n.settingsCsvReadyTitle,
                style: AppTextStyles.xs.copyWith(color: AppColors.success),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniRow(String left, String right) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(left, style: AppTextStyles.xs.copyWith(color: AppColors.textMuted)),
        Text(right, style: AppTextStyles.xs.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SlideMeta {
  const _SlideMeta({
    required this.tag,
    required this.title,
    required this.desc,
    required this.sceneLabels,
  });

  final String tag;
  final String title;
  final String desc;
  final List<String> sceneLabels;
}

class _MiniSparklinePainter extends CustomPainter {
  const _MiniSparklinePainter({
    required this.lineColor,
    required this.pointColor,
  });

  final Color lineColor;
  final Color pointColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final List<Offset> pts = <Offset>[
      Offset(12, size.height * 0.2),
      Offset(size.width * 0.5, size.height * 0.48),
      Offset(size.width - 12, size.height * 0.82),
    ];

    final Path path = Path()
      ..moveTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy);
    canvas.drawPath(path, linePaint);

    final Paint dotPaint = Paint()..color = pointColor;
    for (final Offset p in pts) {
      canvas.drawCircle(p, 4.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniSparklinePainter oldDelegate) =>
      oldDelegate.lineColor != lineColor || oldDelegate.pointColor != pointColor;
}
