import 'package:flutter/material.dart';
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

GoRouter createAppRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: '/auth',
        builder: (BuildContext context, GoRouterState state) =>
            const AuthScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            const HomeScreen(),
      ),
      GoRoute(
        path: '/scanner',
        builder: (BuildContext context, GoRouterState state) =>
            const ScannerScreen(),
      ),
      GoRoute(
        path: '/tickets/review',
        builder: (BuildContext context, GoRouterState state) =>
            const ReviewTicketScreen(),
      ),
      GoRoute(
        path: '/tickets/search',
        builder: (BuildContext context, GoRouterState state) =>
            const SearchTicketsScreen(),
      ),
      GoRoute(
        path: '/tickets/:id',
        builder: (BuildContext context, GoRouterState state) {
          final String id = state.pathParameters['id'] ?? '';
          return TicketDetailsScreen(receiptId: id);
        },
      ),
      GoRoute(
        path: '/analytics',
        builder: (BuildContext context, GoRouterState state) =>
            const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/products/:name/history',
        builder: (BuildContext context, GoRouterState state) {
          final String encoded = state.pathParameters['name'] ?? '';
          return PriceHistoryScreen(
            normalizedName: Uri.decodeComponent(encoded),
          );
        },
      ),
      GoRoute(
        path: '/budgets',
        builder: (BuildContext context, GoRouterState state) =>
            const BudgetsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsScreen(),
      ),
    ],
  );
}
