import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'app/router/app_router.dart';
import 'core/error/failures.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_tokens.dart';
import 'core/widgets/kesta_animated_splash.dart';
import 'core/widgets/theme_transition_host.dart';
import 'features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'features/tickets/data/repositories/supabase_rest_ticket_repository.dart';
import 'features/tickets/presentation/bloc/tickets_cubit.dart';
import 'l10n/app_localizations.dart';
import 'l10n/app_localizations_en.dart';
import 'l10n/app_localizations_es.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    final LocalMemoryTicketRepository webDemoRepo = LocalMemoryTicketRepository(
      useSeedData: true,
    );
    final TicketsCubit cubit = TicketsCubit(webDemoRepo);
    await cubit.initialize();
    runApp(KestaApp(cubit: cubit, initialLocation: '/'));
    return;
  }
  final LocalMemoryTicketRepository localCache = LocalMemoryTicketRepository(
    useSeedData: false,
  );
  final SupabaseRestTicketRepository repository = SupabaseRestTicketRepository(
    localCache: localCache,
  );
  await repository.hydrateSessionAndCache();
  final TicketsCubit cubit = TicketsCubit(repository);
  await cubit.initialize();
  final String startRoute = cubit.state.isAuthenticated ? '/' : '/auth';
  runApp(KestaApp(cubit: cubit, initialLocation: startRoute));
}

class KestaApp extends StatefulWidget {
  const KestaApp({
    required this.cubit,
    this.initialLocation = '/',
    super.key,
  });

  final TicketsCubit cubit;
  final String initialLocation;

  @override
  State<KestaApp> createState() => _KestaAppState();
}

class _KestaAppState extends State<KestaApp> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final GoRouter _router = createAppRouter(
    initialLocation: widget.initialLocation,
  );

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  late bool _showSplash = !_isFlutterTest;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!_isFlutterTest) {
      widget.cubit.startPeriodicSync();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isFlutterTest) {
      unawaited(widget.cubit.syncWithCloud());
    }
  }

  void _showConnectivitySnackBar({
    required bool isOffline,
    required String localeCode,
  }) {
    final ScaffoldMessengerState? messenger = _messengerKey.currentState;
    if (messenger == null) return;
    final AppLocalizations l10n = localeCode.toLowerCase().startsWith('en')
        ? AppLocalizationsEn()
        : AppLocalizationsEs();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(AppTokens.space16),
          shape: const RoundedRectangleBorder(borderRadius: AppTokens.borderMd),
          backgroundColor: isOffline ? AppColors.warning : AppColors.accent,
          duration: Duration(seconds: isOffline ? 4 : 3),
          content: Row(
            children: <Widget>[
              Icon(
                isOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                color: isOffline ? Colors.black : AppColors.onAccent,
                size: 20,
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Text(
                  isOffline
                      ? l10n.offlineSnackbar
                      : l10n.onlineRestoredSnackbar,
                  style: AppTextStyles.smMedium.copyWith(
                    color: isOffline ? Colors.black : AppColors.onAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TicketsCubit>.value(
      value: widget.cubit,
      child: BlocListener<TicketsCubit, TicketsState>(
        listenWhen: (TicketsState prev, TicketsState curr) =>
            prev.isOfflineSimulated != curr.isOfflineSimulated ||
            (prev.isAuthenticated &&
                !curr.isAuthenticated &&
                curr.failure?.code == AppErrorCode.authSessionExpired),
        listener: (BuildContext _, TicketsState state) {
          if (!state.isAuthenticated &&
              state.failure?.code == AppErrorCode.authSessionExpired) {
            _messengerKey.currentState?.hideCurrentSnackBar();
            _router.go('/auth');
            return;
          }
          if (!state.isAuthenticated) {
            _messengerKey.currentState?.hideCurrentSnackBar();
            return;
          }
          _showConnectivitySnackBar(
            isOffline: state.isOfflineSimulated,
            localeCode: state.user.preferredLocale,
          );
        },
        child: BlocBuilder<TicketsCubit, TicketsState>(
        buildWhen: (TicketsState prev, TicketsState curr) =>
            prev.user.preferredLocale != curr.user.preferredLocale ||
            prev.user.themePreference != curr.user.themePreference,
        builder: (BuildContext context, TicketsState state) {
          final Locale currentLocale = Locale(state.user.preferredLocale);
          final ThemeMode themeMode = state.user.themePreference == 'light'
              ? ThemeMode.light
              : (state.user.themePreference == 'system'
                  ? ThemeMode.system
                  : ThemeMode.dark);

          final Brightness systemBrightness =
              WidgetsBinding.instance.platformDispatcher.platformBrightness;
          final bool isLight = themeMode == ThemeMode.light ||
              (themeMode == ThemeMode.system &&
                  systemBrightness == Brightness.light);
          if (!ThemeTransitionHost.isTransitioning) {
            AppColors.isLightMode = isLight;
          }

          return ThemeTransitionHost(
            child: MaterialApp.router(
              scaffoldMessengerKey: _messengerKey,
              title: 'Kesta',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              themeAnimationDuration: const Duration(milliseconds: 300),
              themeAnimationCurve: Curves.easeInOutCubic,
              locale: currentLocale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              routerConfig: _router,
              builder: (BuildContext context, Widget? child) {
                ThemeTransitionHost.watch(context);
                if (child == null) return const SizedBox.shrink();
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness:
                        isLight ? Brightness.dark : Brightness.light,
                    systemNavigationBarColor: AppColors.bg,
                    systemNavigationBarIconBrightness:
                        isLight ? Brightness.dark : Brightness.light,
                    systemNavigationBarContrastEnforced: false,
                  ),
                  child: ColoredBox(
                    color: AppColors.bg,
                    child: Stack(
                      children: <Widget>[
                        SafeArea(
                          top: false,
                          left: false,
                          right: false,
                          bottom: true,
                          child: child,
                        ),
                        if (_showSplash)
                          Positioned.fill(
                            child: KestaAnimatedSplashOverlay(
                              onFinished: () {
                                if (mounted) {
                                  setState(() => _showSplash = false);
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      ),
    );
  }
}
