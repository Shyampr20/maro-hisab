import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = ref.watch(baseProvider);
    final balances = ref.watch(balancesProvider).valueOrNull ?? <String, double>{};
    final accounts = ref.watch(accountsProvider).valueOrNull ?? <Account>[];
    final cats = {
      for (final c in ref.watch(categoriesProvider).valueOrNull ?? <Category>[]) c.id: c,
    };
    final txs = ref.watch(txRangeProvider(monthRange(DateTime.now()))).valueOrNull ?? <TxItem>[];

    final total = balances.values.fold<double>(0, (a, b) => a + b);
    double inc = 0, exp = 0;
    for (final t in txs) {
      if (t.isIncome) {
        inc += t.amountBase;
      } else {
        exp += t.amountBase;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.appName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppTheme.primaryGreen,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(AppStrings.totalBalance,
                      style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(Fmt.money(total, base),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 4),
            child: Text(AppStrings.thisMonth, style: TextStyle(color: Colors.black54)),
          ),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: AppStrings.income,
                  amount: Fmt.money(inc, base),
                  icon: Icons.south_west,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  label: AppStrings.expense,
                  amount: Fmt.money(exp, base),
                  icon: Icons.north_east,
                  color: AppTheme.expenseRed,
                ),
              ),
            ],
          ),
          const SectionTitle('ખાતાં'),
          Card(
            child: Column(
              children: [
                for (final a in accounts)
                  ListTile(
                    leading: Icon(
                      a.type == 'bank'
                          ? Icons.account_balance
                          : (a.type == 'upi' ? Icons.qr_code_2 : Icons.payments_outlined),
                      color: AppTheme.primaryGreen,
                    ),
                    title: Text(a.name),
                    subtitle: Text(Account.typeLabel(a.type)),
                    trailing: Text(Fmt.money(balances[a.id] ?? 0, base),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                if (accounts.isEmpty)
                  const Padding(padding: EdgeInsets.all(16), child: Text('કોઈ ખાતું નથી')),
              ],
            ),
          ),
          const SectionTitle('તાજેતરના વ્યવહારો'),
          if (txs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('આ મહિને હજી કોઈ વ્યવહાર નથી. + દબાવીને ઉમેરો.'),
            ),
          for (final t in txs.take(5))
            TxTile(
              tx: t,
              cat: cats[t.categoryId],
              base: base,
              onTap: () => context.push('/add', extra: t),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
