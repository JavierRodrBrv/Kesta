import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'app/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/theme_transition_host.dart';
import 'features/tickets/data/repositories/local_memory_ticket_repository.dart';
import 'features/tickets/data/repositories/supabase_rest_ticket_repository.dart';
import 'features/tickets/presentation/bloc/tickets_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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

class _KestaAppState extends State<KestaApp> {
  late final GoRouter _router = createAppRouter(
    initialLocation: widget.initialLocation,
  );

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TicketsCubit>.value(
      value: widget.cubit,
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

          return MaterialApp.router(
            title: 'Kesta',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            themeAnimationDuration: const Duration(milliseconds: 300),
            themeAnimationCurve: Curves.easeInOutCubic,
            locale: currentLocale,
            supportedLocales: const <Locale>[
              Locale('es'),
              Locale('en'),
            ],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: _router,
            builder: (BuildContext context, Widget? child) {
              if (child == null) return const SizedBox.shrink();
              return ThemeTransitionHost(child: child);
            },
          );
        },
      ),
    );
  }
}
