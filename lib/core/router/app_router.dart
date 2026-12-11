import 'package:go_router/go_router.dart';

import '../../features/common/placeholder_page.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/home/home_shell.dart';
import '../l10n/app_strings.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          HomeShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/', builder: (context, state) => const DashboardPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/transactions',
            builder: (context, state) =>
                const PlaceholderPage(title: AppStrings.transactions),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/reports',
            builder: (context, state) =>
                const PlaceholderPage(title: AppStrings.reports),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/settings',
            builder: (context, state) =>
                const PlaceholderPage(title: AppStrings.settings),
          ),
        ]),
      ],
    ),
  ],
);
