import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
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

  Future<void> _exportAndShareCsv(BuildContext context, String locale) async {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final String? csv = await cubit.generateCsvExport(
      deductibleOnly: _deductibleOnly,
    );
    if (!context.mounted || csv == null) return;

    bool sharedNatively = false;
    try {
      final Directory dir = await getTemporaryDirectory();
      final File file = File('${dir.path}/gastos_kesta.csv');
      await file.writeAsString(csv);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
          subject: 'Libro de Gastos e IVA — Kesta',
        ),
      );
      sharedNatively = true;
    } catch (_) {}

    if (!sharedNatively && context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            AppStrings.csvReadyTitle(locale),
            style: AppTextStyles.baseSemiBold,
          ),
          content: SingleChildScrollView(
            child: SelectableText(csv, style: AppTextStyles.xs),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(AppStrings.close(locale)),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _confirmAccountDeletion(BuildContext context, String locale) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          AppStrings.deleteAccountDialogTitle(locale),
          style: AppTextStyles.baseSemiBold,
        ),
        content: Text(
          AppStrings.deleteAccountDialogDesc(locale),
          style: AppTextStyles.sm,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.cancel(locale)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              AppStrings.deleteAccountConfirm(locale),
              style: AppTextStyles.smMedium.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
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
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Valorar Kesta', style: AppTextStyles.baseSemiBold),
        content: Text(
          '¡Gracias por confiar en Kesta! Tu reseña nos ayuda a seguir evolucionando el motor de lectura de tickets.',
          style: AppTextStyles.sm,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cerrar', style: AppTextStyles.sm),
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
                    '¡Muchas gracias por tu valoración 5 estrellas!',
                    style: AppTextStyles.smMedium,
                  ),
                ),
              );
            },
            child: const Text('Valorar con 5 ★'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (BuildContext context, TicketsState state) {
        final String locale = state.user.preferredLocale;
        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            leading: IconButton(
              tooltip: AppStrings.back(locale),
              icon: Icon(Icons.arrow_back_rounded, color: AppColors.accentText),
              onPressed: () => context.pop(),
            ),
            title: Text(AppStrings.settingsTitle(locale)),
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
                                    : (AppStrings.isEnglish(locale) ? 'My Account' : 'Mi Cuenta'),
                                style: AppTextStyles.baseSemiBold,
                              ),
                              const SizedBox(height: AppTokens.space4),
                              Text(
                                state.user.email.isNotEmpty
                                    ? state.user.email
                                    : (AppStrings.isEnglish(locale) ? 'No account connected' : 'Sin cuenta conectada'),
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
                              AppStrings.aiScannerTitle(locale),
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
                                AppStrings.freemiumBadge(locale),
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
                          AppStrings.aiScannerDesc(locale),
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
                                      AppStrings.unlimitedScannerTitle(locale),
                                      style: AppTextStyles.smMedium,
                                    ),
                                    const SizedBox(height: AppTokens.space4),
                                    Text(
                                      AppStrings.unlimitedScannerDesc(locale),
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

                  // Preferencias y Red
                  Material(
                    color: AppColors.surface,
                    borderRadius: AppTokens.borderLg,
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space20),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          AppStrings.preferencesTitle(locale),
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
                                  AppStrings.themeLabel(locale),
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
                                    label: Text(AppStrings.themeDark(locale)),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'light',
                                    label: Text(AppStrings.themeLight(locale)),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'system',
                                    label: Text(AppStrings.themeSystem(locale)),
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
                              AppStrings.languageLabel(locale),
                              style: AppTextStyles.sm,
                            ),
                            const SizedBox(height: AppTokens.space8),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<String>(
                                segments: const <ButtonSegment<String>>[
                                  ButtonSegment<String>(
                                    value: 'es',
                                    label: Text('Español'),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'en',
                                    label: Text('English'),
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
                              AppStrings.currencyLabel(locale),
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
                        Divider(
                          height: AppTokens.space20,
                          color: AppColors.border,
                        ),

                        // Switch de Modo Offline
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: AppColors.accentText,
                          title: Text(
                            AppStrings.offlineModeTitle(locale),
                            style: AppTextStyles.sm,
                          ),
                          subtitle: Text(
                            AppStrings.offlineModeDesc(locale),
                            style: AppTextStyles.xs,
                          ),
                          value: state.isOfflineSimulated,
                          onChanged: (bool val) {
                            context.read<TicketsCubit>().toggleOfflineMode(val);
                          },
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
                          AppStrings.helpAndLegalTitle(locale),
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
                            AppStrings.tutorialTitle(locale),
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            AppStrings.tutorialSubtitle(locale),
                            style: AppTextStyles.xs,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          onTap: () => showTutorialDialog(context),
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
                            AppStrings.privacyTitle(locale),
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            AppStrings.privacySubtitle(locale),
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
                            AppStrings.eulaTitle(locale),
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            AppStrings.eulaSubtitle(locale),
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
                            AppStrings.contactTitle(locale),
                            style: AppTextStyles.smMedium,
                          ),
                          subtitle: Text(
                            AppStrings.contactSubtitle(locale),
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
                            AppStrings.rateAppTitle(locale),
                            style: AppTextStyles.smMedium,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          onTap: () => _showRatingDialog(context),
                        ),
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
                          AppStrings.accountingExportTitle(locale),
                          style: AppTextStyles.baseSemiBold,
                        ),
                        const SizedBox(height: AppTokens.space8),
                        Text(
                          AppStrings.accountingExportDesc(locale),
                          style: AppTextStyles.xs,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: AppColors.accentText,
                          title: Text(
                            AppStrings.deductibleOnlyLabel(locale),
                            style: AppTextStyles.sm,
                          ),
                          value: _deductibleOnly,
                          onChanged: (bool val) {
                            setState(() => _deductibleOnly = val);
                          },
                        ),
                        const SizedBox(height: AppTokens.space8),
                        PrimaryGradientButton(
                          label: AppStrings.downloadCsvButton(locale),
                          icon: Icons.download_rounded,
                          onPressed: () => _exportAndShareCsv(context, locale),
                        ),
                      ],
                    ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space20),

                  // Versión de la app
                  Center(
                    child: Text(
                      AppStrings.appVersionLabel(locale),
                      style: AppTextStyles.xs.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),

                  SecondaryActionButton(
                    label: AppStrings.signOut(locale),
                    icon: Icons.logout_rounded,
                    onPressed: () async {
                      await context.read<TicketsCubit>().signOut();
                      if (context.mounted) {
                        context.go('/auth');
                      }
                    },
                  ),
                  const SizedBox(height: AppTokens.space12),
                  SecondaryActionButton(
                    label: AppStrings.deleteAccountTitle(locale),
                    icon: Icons.delete_forever_rounded,
                    isDestructive: true,
                    onPressed: () => _confirmAccountDeletion(context, locale),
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