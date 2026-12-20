import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_button_loader.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../updates/data/repositories/github_app_update_repository.dart';
import '../../../updates/domain/entities/app_update_info.dart';
import '../../../updates/presentation/widgets/app_update_dialog.dart';
import '../bloc/tickets_cubit.dart';
import '../widgets/settings_help_modals.dart';

/// S10 — Perfil, Ajustes, Tema, Privacidad, EULA, Tutorial y Exportación CSV
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _deductibleOnly = false;
  bool _checkingUpdates = false;
  String _appVersionLabel = 'v1.2.1 (Build 4)';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      final String buildSuffix =
          info.buildNumber.isNotEmpty ? ' (Build ${info.buildNumber})' : '';
      setState(() {
        _appVersionLabel = 'v${info.version}$buildSuffix';
      });
    } catch (_) {
      // Keep default label in headless/unit test environments
    }
  }

  Future<void> _checkForUpdates(BuildContext context) async {
    if (_checkingUpdates) return;
    setState(() => _checkingUpdates = true);

    final GithubAppUpdateRepository repo = GithubAppUpdateRepository();
    final Either<Failure, AppUpdateInfo?> result = await repo.checkForUpdate(
      ignoreDismissed: true,
    );

    if (!mounted) return;
    setState(() => _checkingUpdates = false);
    if (!context.mounted) return;

    final AppLocalizations l10n = context.l10n;
    result.fold(
      (Failure _) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.danger,
            content: Text(
              l10n.settingsUpdateCheckError,
              style: AppTextStyles.smMedium.copyWith(color: AppColors.onAccent),
            ),
          ),
        );
      },
      (AppUpdateInfo? info) {
        if (info != null) {
          showAppUpdateDialog(context, info: info, repository: repo);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.accent,
              content: Text(
                l10n.settingsUpToDateSnackbar,
                style: AppTextStyles.smMedium.copyWith(
                  color: AppColors.onAccent,
                ),
              ),
            ),
          );
        }
      },
    );
  }

  Future<void> _exportAndShareCsv(BuildContext context) async {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final AppLocalizations l10n = context.l10n;
    final String? csv = await cubit.generateCsvExport(
      deductibleOnly: _deductibleOnly,
    );
    if (!context.mounted) return;
    if (csv == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            localizedFailureMessage(
              cubit.state.failure,
              l10n,
              fallback: cubit.state.errorMessage ?? l10n.settingsCsvExportError,
            ),
            style: AppTextStyles.smMedium.copyWith(color: AppColors.onAccent),
          ),
        ),
      );
      return;
    }

    final RenderBox? box = context.findRenderObject() as RenderBox?;
    final Rect shareOrigin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : const Rect.fromLTWH(0, 0, 1, 1);

    bool sharedNatively = false;
    try {
      final Directory dir = await getTemporaryDirectory();
      final File file = File('${dir.path}/gastos_kesta.csv');
      await file.writeAsString(csv);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
          subject: '${l10n.settingsAccountingExportTitle} — ${l10n.appTitle}',
          sharePositionOrigin: shareOrigin,
        ),
      );
      sharedNatively = true;
    } catch (_) {}

    if (!sharedNatively && context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (BuildContext ctx) {
          final AppLocalizations dialogL10n = ctx.l10n;
          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(
              dialogL10n.settingsCsvReadyTitle,
              style: AppTextStyles.baseSemiBold,
            ),
            content: SingleChildScrollView(
              child: SelectableText(csv, style: AppTextStyles.xs),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(dialogL10n.actionClose),
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        final AppLocalizations l10n = ctx.l10n;
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(borderRadius: AppTokens.borderLg),
          title: Text(
            l10n.settingsSignOutConfirmTitle,
            style: AppTextStyles.baseSemiBold,
          ),
          content: Text(
            l10n.settingsSignOutConfirmDesc,
            style: AppTextStyles.sm,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.actionCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                l10n.settingsSignOut,
                style: AppTextStyles.smMedium.copyWith(color: AppColors.danger),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed == true && context.mounted) {
      await context.read<TicketsCubit>().signOut();
      if (context.mounted) {
        context.go('/auth');
      }
    }
  }

  Future<void> _confirmAccountDeletion(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        final AppLocalizations l10n = ctx.l10n;
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            l10n.settingsDeleteAccountDialogTitle,
            style: AppTextStyles.baseSemiBold,
          ),
          content: Text(
            l10n.settingsDeleteAccountDialogDesc,
            style: AppTextStyles.sm,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.actionCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                l10n.settingsDeleteAccountConfirm,
                style: AppTextStyles.smMedium.copyWith(color: AppColors.danger),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed == true && context.mounted) {
      await context.read<TicketsCubit>().deleteAccount();
      if (context.mounted) {
        context.go('/auth');
      }
    }
  }

  void _showRatingDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        final AppLocalizations l10n = ctx.l10n;
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            l10n.settingsRateDialogTitle,
            style: AppTextStyles.baseSemiBold,
          ),
          content: Text(
            l10n.settingsRateDialogDesc,
            style: AppTextStyles.sm,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.actionClose, style: AppTextStyles.sm),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.accent,
                    content: Text(
                      l10n.settingsRateThanks,
                      style: AppTextStyles.smMedium.copyWith(
                        color: AppColors.onAccent,
                      ),
                    ),
                  ),
                );
              },
              child: Text(l10n.settingsRateAppTitle),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
    final bool isEn = l10n.localeName.toLowerCase().startsWith('en');
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (BuildContext context, TicketsState state) {
        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            leading: IconButton(
              tooltip: l10n.actionBack,
              icon: Icon(Icons.arrow_back_rounded, color: AppColors.accentText),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
            title: Text(l10n.settingsTitle),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.maxContentWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.all(AppTokens.space20),
                children: <Widget>[
                  // Tarjeta de Usuario
                  Container(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppTokens.borderLg,
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.accent,
                          child: Text(
                            state.user.avatarInitial,
                            style: AppTextStyles.baseSemiBold.copyWith(
                              color: AppColors.onAccent,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTokens.space16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                state.user.displayName.isNotEmpty
                                    ? state.user.displayName
                                    : (isEn ? 'My Account' : 'Mi Cuenta'),
                                style: AppTextStyles.baseSemiBold,
                              ),
                              const SizedBox(height: AppTokens.space4),
                              Text(
                                state.user.email.isNotEmpty
                                    ? state.user.email
                                    : (isEn
                                        ? 'No account connected'
                                        : 'Sin cuenta conectada'),
                                style: AppTextStyles.xs,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space20),

                  // Escáner Inteligente con IA (Freemium)
                  Container(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppTokens.borderLg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppTokens.space8,
                          runSpacing: AppTokens.space8,
                          children: <Widget>[
                            Text(
                              l10n.settingsAiScannerTitle,
                              style: AppTextStyles.baseSemiBold,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.space8,
                                vertical: AppTokens.space4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.15),
                                borderRadius: AppTokens.borderPill,
                                border: Border.all(
                                  color: AppColors.accent.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                l10n.settingsFreemiumBadge,
                                style: AppTextStyles.xs.copyWith(
                                  color: AppColors.accentText,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.space8),
                        Text(
                          l10n.settingsAiScannerDesc,
                          style: AppTextStyles.xs,
                        ),
                        const SizedBox(height: AppTokens.space16),
                        Container(
                          padding: const EdgeInsets.all(AppTokens.space12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: AppTokens.borderMd,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.accentText,
                                size: 24,
                              ),
                              const SizedBox(width: AppTokens.space12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      l10n.settingsUnlimitedScannerTitle,
                                      style: AppTextStyles.smMedium,
                                    ),
                                    const SizedBox(height: AppTokens.space4),
                                    Text(
                                      l10n.settingsUnlimitedScannerDesc,
                                      style: AppTextStyles.xs.copyWith(
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space20),

                  // Preferencias
                  Material(
                    color: AppColors.surface,
                    borderRadius: AppTokens.borderLg,
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space20),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.settingsPreferencesTitle,
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: AppTokens.space16),

                        // Selector de Tema (Oscuro / Claro / Auto)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  l10n.settingsThemeLabel,
                                  style: AppTextStyles.sm,
                                ),
                                const SizedBox(width: AppTokens.space8),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 320),
                                  switchInCurve: Curves.easeOutBack,
                                  switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (
                                    Widget child,
                                    Animation<double> animation,
                                  ) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: ScaleTransition(
                                        scale: animation,
                                        child: RotationTransition(
                                          turns: Tween<double>(
                                            begin: 0.75,
                                            end: 1.0,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Icon(
                                    state.user.themePreference == 'light'
                                        ? Icons.light_mode_rounded
                                        : (state.user.themePreference == 'system'
                                            ? Icons.brightness_auto_rounded
                                            : Icons.dark_mode_rounded),
                                    key: ValueKey<String>(
                                      state.user.themePreference,
                                    ),
                                    size: 18,
                                    color: AppColors.accentText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppTokens.space8),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<String>(
                                segments: <ButtonSegment<String>>[
                                  ButtonSegment<String>(
                                    value: 'dark',
                                    label: Text(l10n.settingsThemeDark),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'light',
                                    label: Text(l10n.settingsThemeLight),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'system',
                                    label: Text(l10n.settingsThemeSystem),
                                  ),
                                ],
                                selected: <String>{state.user.themePreference},
                                onSelectionChanged: (Set<String> s) {
                                  final String nextTheme = s.first;
                                  final TicketsCubit cubit =
                                      context.read<TicketsCubit>();
                                  final ThemeTransitionHostState? host =
                                      ThemeTransitionHost.of(context);
                                  if (host != null) {
                                    final Brightness systemBrightness =
                                        WidgetsBinding.instance
                                            .platformDispatcher
                                            .platformBrightness;
                                    final bool targetIsLight =
                                        nextTheme == 'light' ||
                                            (nextTheme == 'system' &&
                                                systemBrightness ==
                                                    Brightness.light);
                                    host.switchTheme(
                                      targetIsLight: targetIsLight,
                                      onSwitch: () => cubit
                                          .changeThemePreference(nextTheme),
                                    );
                                  } else {
                                    cubit.changeThemePreference(nextTheme);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: AppTokens.space20,
                          color: AppColors.border,
                        ),

                        // Selector de Idioma (ES / EN)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsLanguageLabel,
                              style: AppTextStyles.sm,
                            ),
                            const SizedBox(height: AppTokens.space8),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<String>(
                                segments: const <ButtonSegment<String>>[
                                  ButtonSegment<String>(
                                    value: 'es',
                                    tooltip: 'Español',
                                    label: Text(
                                      '🇪🇸',
                                      semanticsLabel: 'Español',
                                      style: TextStyle(fontSize: 20),
                                    ),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'en',
                                    tooltip: 'English',
                                    label: Text(
                                      '🇬🇧',
                                      semanticsLabel: 'English',
                                      style: TextStyle(fontSize: 20),
                                    ),
                                  ),
                                ],
                                selected: <String>{state.user.preferredLocale},
                                onSelectionChanged: (Set<String> s) {
                                  context.read<TicketsCubit>().changeLocale(s.first);
                                },
                              ),
                            ),
                          ],
                        ),
                        Divider(
                          height: AppTokens.space20,
                          color: AppColors.border,
                        ),

                        // Selector de Moneda Principal
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsCurrencyLabel,
                              style: AppTextStyles.sm,
                            ),
                            const SizedBox(height: AppTokens.space8),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<String>(
                                segments: const <ButtonSegment<String>>[
                                  ButtonSegment<String>(
                                    value: 'EUR',
                                    label: Text('EUR €'),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'USD',
                                    label: Text(r'USD $'),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'GBP',
                                    label: Text('GBP £'),
                                  ),
                                ],
                                selected: <String>{state.user.defaultCurrency},
                                onSelectionChanged: (Set<String> s) {
                                  context.read<TicketsCubit>().changeCurrency(s.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space20),

                  // Ayuda y Legal (Tutorial, Privacidad, EULA, Contacto)
                  Material(
                    color: AppColors.surface,
                    borderRadius: AppTokens.borderLg,
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space20),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.settingsHelpAndLegalTitle,
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: AppTokens.space8),

                        // 1. Ver el tutorial
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.play_circle_outline_rounded,
                              color: AppColors.accentText,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            l10n.settingsTutorialTitle,
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            l10n.settingsTutorialSubtitle,
                            style: AppTextStyles.xs,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          onTap: () =>
                              context.push('/onboarding?fromSettings=true'),
                        ),
                        Divider(height: 1, color: AppColors.border),

                        // 2. Privacidad
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.shield_outlined,
                              color: AppColors.accentText,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            l10n.settingsPrivacyTitle,
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            l10n.settingsPrivacySubtitle,
                            style: AppTextStyles.xs,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          onTap: () => showPrivacyModal(context),
                        ),
                        Divider(height: 1, color: AppColors.border),

                        // 3. EULA
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.description_outlined,
                              color: AppColors.accentText,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            l10n.settingsEulaTitle,
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            l10n.settingsEulaSubtitle,
                            style: AppTextStyles.xs,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          onTap: () => showEulaModal(context),
                        ),
                        Divider(height: 1, color: AppColors.border),

                        // 4. Contáctanos
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.mail_outline_rounded,
                              color: AppColors.accentText,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            l10n.settingsContactTitle,
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            l10n.settingsContactSubtitle,
                            style: AppTextStyles.xs,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          onTap: () => showContactModal(context),
                        ),
                        Divider(height: 1, color: AppColors.border),

                        // 5. Valorar la app
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.star_outline_rounded,
                              color: Color(0xFFFBBF24),
                              size: 20,
                            ),
                          ),
                          title: Text(
                            l10n.settingsRateAppTitle,
                            style: AppTextStyles.smMedium,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          onTap: () => _showRatingDialog(context),
                        ),
                        if (!kIsWeb) ...<Widget>[
                          Divider(height: 1, color: AppColors.border),
                          // 6. Buscar actualizaciones
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.system_update_rounded,
                                color: AppColors.accentText,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              l10n.settingsCheckUpdatesTitle,
                              style: AppTextStyles.smMedium,
                            ),
                            subtitle: Text(
                              l10n.settingsCheckUpdatesSubtitle,
                              style: AppTextStyles.xs,
                            ),
                            trailing: _checkingUpdates
                                ? KestaButtonStatusIcon(
                                    state: KestaButtonState.loading,
                                    size: 20,
                                    color: AppColors.accentText,
                                  )
                                : Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                            onTap: _checkingUpdates
                                ? null
                                : () => _checkForUpdates(context),
                          ),
                        ],
                      ],
                    ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space20),

                  // Exportación Contable
                  Material(
                    color: AppColors.surface,
                    borderRadius: AppTokens.borderLg,
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space20),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.settingsAccountingExportTitle,
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: AppTokens.space8),
                        Text(
                          l10n.settingsAccountingExportDesc,
                          style: AppTextStyles.xs,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: AppColors.accentText,
                          title: Text(
                            l10n.settingsDeductibleOnlyLabel,
                            style: AppTextStyles.sm,
                          ),
                          value: _deductibleOnly,
                          onChanged: (bool val) {
                            setState(() => _deductibleOnly = val);
                          },
                        ),
                        const SizedBox(height: AppTokens.space8),
                        PrimaryGradientButton(
                          label: l10n.settingsDownloadCsvButton,
                          icon: Icons.download_rounded,
                          onPressed: () => _exportAndShareCsv(context),
                        ),
                      ],
                    ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space20),

                  // Versión de la app (sincronizada con pubspec.yaml via PackageInfo)
                  Center(
                    child: Text(
                      _appVersionLabel,
                      style: AppTextStyles.xs.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),

                  SecondaryActionButton(
                    label: l10n.settingsSignOut,
                    icon: Icons.logout_rounded,
                    onPressed: () => _confirmSignOut(context),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  SecondaryActionButton(
                    label: l10n.settingsDeleteAccountTitle,
                    icon: Icons.delete_forever_rounded,
                    isDestructive: true,
                    onPressed: () => _confirmAccountDeletion(context),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}