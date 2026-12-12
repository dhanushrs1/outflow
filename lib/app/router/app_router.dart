import '../../features/authentication/application/auth_providers.dart';
import '../../features/authentication/presentation/sign_in_screen.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/foundation_components.dart';
import '../../core/widgets/outflow_navigation_bar.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/expenses/presentation/add_expense_screen.dart';
import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/expenses/application/form_navigation_guard.dart';
import '../../features/expenses/presentation/expense_details_screen.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const history = '/history';
  static const addExpense = '/add-expense';
  static const analytics = '/analytics';
  static const profile = '/profile';
}

String? authRedirect(AuthView view, String path) {
  if (view.phase == SessionPhase.restoring) {
    return path == '/splash' ? null : '/splash';
  }
  if (view.user == null) return path == '/sign-in' ? null : '/sign-in';
  return path == '/sign-in' || path == '/splash' ? AppRoutes.home : null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    redirect: (context, state) =>
        authRedirect(ref.read(authViewProvider), state.uri.path),
    errorBuilder: (context, state) => Scaffold(
      body: ScreenContainer(
        title: 'Page unavailable',
        description: 'This destination could not be found.',
        children: [
          PrimaryButton(
            label: 'Back to Home',
            onPressed: () => context.go(AppRoutes.home),
          ),
        ],
      ),
    ),
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(child: LoadingState(message: 'Restoring your session…')),
        ),
      ),
      GoRoute(
        path: '/expense/:id',
        builder: (context, state) =>
            ExpenseDetailsScreen(id: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) =>
                AddExpenseScreen(expenseId: state.pathParameters['id']!),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => Scaffold(
          body: navigationShell,
          bottomNavigationBar: OutflowNavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onSelected: (index) async {
              if (navigationShell.currentIndex == 2 && index != 2) {
                final guard = ref.read(expenseFormGuardProvider);
                if (guard != null && !await guard()) return;
              }
              navigationShell.goBranch(index);
            },
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.addExpense,
                builder: (context, state) => AddExpenseScreen(
                  initialDate: DateTime.tryParse(
                    state.uri.queryParameters['date'] ?? '',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.analytics,
                builder: (context, state) => const AnalyticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
