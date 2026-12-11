import 'package:go_router/go_router.dart';

import '../../data/models.dart';
import '../../features/budget/budget_page.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/home/home_shell.dart';
import '../../features/reports/reports_page.dart';
import '../../features/settings/accounts_page.dart';
import '../../features/settings/categories_page.dart';
import '../../features/settings/rates_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/transactions/transaction_form_page.dart';
import '../../features/transactions/transactions_page.dart';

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
          GoRoute(path: '/transactions', builder: (context, state) => const TransactionsPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/reports', builder: (context, state) => const ReportsPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/budget', builder: (context, state) => const BudgetPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/settings', builder: (context, state) => const SettingsPage()),
        ]),
      ],
    ),
    GoRoute(
      path: '/add',
      builder: (context, state) => TransactionFormPage(tx: state.extra as TxItem?),
    ),
    GoRoute(path: '/accounts', builder: (context, state) => const AccountsPage()),
    GoRoute(path: '/categories', builder: (context, state) => const CategoriesPage()),
    GoRoute(path: '/rates', builder: (context, state) => const RatesPage()),
  ],
);
