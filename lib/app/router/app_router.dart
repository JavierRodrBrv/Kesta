import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../features/tickets/presentation/screens/s01_auth_screen.dart';
import '../../features/tickets/presentation/screens/s02_home_screen.dart';
import '../../features/tickets/presentation/screens/s03_scanner_screen.dart';
import '../../features/tickets/presentation/screens/s04_review_ticket_screen.dart';
import '../../features/tickets/presentation/screens/s05_ticket_details_screen.dart';
import '../../features/tickets/presentation/screens/s06_search_screen.dart';
import '../../features/tickets/presentation/screens/s07_analytics_screen.dart';
import '../../features/tickets/presentation/screens/s08_price_history_screen.dart';
import '../../features/tickets/presentation/screens/s09_budgets_screen.dart';
import '../../features/tickets/presentation/screens/s10_settings_screen.dart';
import '../../features/tickets/presentation/screens/s11_onboarding_screen.dart';
import '../../features/tickets/presentation/screens/s12_recurring_expenses_screen.dart';
import 'app_transitions.dart';

GoRouter createAppRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (BuildContext context, GoRouterState state) {
      final String fragment = state.uri.fragment;
      if (state.matchedLocation != '/auth-callback' &&
          (fragment.contains('access_token=') ||
              state.uri.host == 'auth-callback')) {
        return fragment.isNotEmpty
            ? '/auth-callback#$fragment'
            : '/auth-callback';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/auth-callback',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.fade(
          key: state.pageKey,
          child: AuthCallbackScreen(uri: state.uri),
        ),
      ),
      GoRoute(
        path: '/reset-password',
        pageBuilder: (BuildContext context, GoRouterState state) {
          final Map<String, String?>? extra =
              state.extra as Map<String, String?>?;
          return AppPageTransitions.fade(
            key: state.pageKey,
            child: ResetPasswordScreen(
              recoveryAccessToken: extra?['accessToken'],
              recoveryRefreshToken: extra?['refreshToken'],
            ),
          );
        },
      ),
      GoRoute(
        path: '/auth',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.fade(
          key: state.pageKey,
          child: const AuthScreen(),
        ),
      ),
      GoRoute(
        path: '/',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: '/scanner',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.modalSlideUp(
          key: state.pageKey,
          child: const ScannerScreen(),
        ),
      ),
      GoRoute(
        path: '/tickets/review',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.sharedAxisHorizontal(
          key: state.pageKey,
          child: const ReviewTicketScreen(),
        ),
      ),
      GoRoute(
        path: '/tickets/search',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.modalSlideUp(
          key: state.pageKey,
          child: const SearchTicketsScreen(),
        ),
      ),
      GoRoute(
        path: '/tickets/:id',
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String id = state.pathParameters['id'] ?? '';
          return AppPageTransitions.drillDown(
            key: state.pageKey,
            child: TicketDetailsScreen(receiptId: id),
          );
        },
      ),
      GoRoute(
        path: '/analytics',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const AnalyticsScreen(),
        ),
      ),
      GoRoute(
        path: '/products/history',
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return AppPageTransitions.drillDown(
            key: state.pageKey,
            child: PriceHistoryScreen(
              normalizedName: name,
            ),
          );
        },
      ),
      GoRoute(
        path: '/products/:name/history',
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.pathParameters['name'] ?? '';
          return AppPageTransitions.drillDown(
            key: state.pageKey,
            child: PriceHistoryScreen(
              normalizedName: name,
            ),
          );
        },
      ),
      GoRoute(
        path: '/budgets',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const BudgetsScreen(),
        ),
      ),
      GoRoute(
        path: '/recurring',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const RecurringExpensesScreen(),
        ),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            AppPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (BuildContext context, GoRouterState state) {
          final bool fromSettings =
              state.uri.queryParameters['fromSettings'] == 'true';
          return AppPageTransitions.modalSlideUp(
            key: state.pageKey,
            child: OnboardingTutorialScreen(fromSettings: fromSettings),
          );
        },
      ),
    ],
  );
}
