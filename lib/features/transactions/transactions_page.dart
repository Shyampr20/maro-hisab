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

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});
  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String _filter = 'all';

  void _shift(int d) => setState(() => _month = DateTime(_month.year, _month.month + d));

  List<Widget> _items(List<TxItem> list, Map<String, Category> cats, String base) {
    final out = <Widget>[];
    String? last;
    for (final t in list) {
      final k = Fmt.date(t.date);
      if (k != last) {
        out.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(k,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
        ));
        last = k;
      }
      out.add(TxTile(
        tx: t,
        cat: cats[t.categoryId],
        base: base,
        onTap: () => context.push('/add', extra: t),
      ));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final base = ref.watch(baseProvider);
    final async = ref.watch(txRangeProvider(monthRange(_month)));
    final cats = {
      for (final c in ref.watch(categoriesProvider).valueOrNull ?? <Category>[]) c.id: c,
    };

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.transactions)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('ભૂલ: $e')),
        data: (all) {
          double inc = 0, exp = 0;
          for (final t in all) {
            if (t.isIncome) {
              inc += t.amountBase;
            } else {
              exp += t.amountBase;
            }
          }
          final list = _filter == 'all'
              ? all
              : all.where((t) => t.type == _filter).toList();
          return Column(
            children: [
              PeriodBar(
                label: Fmt.month(_month),
                onPrev: () => _shift(-1),
                onNext: () => _shift(1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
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
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: SegmentedButton<String>(
                  segments: const <ButtonSegment<String>>[
                    ButtonSegment(value: 'all', label: Text('બધા')),
                    ButtonSegment(value: 'income', label: Text('આવક')),
                    ButtonSegment(value: 'expense', label: Text('ખર્ચ')),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('કોઈ વ્યવહાર નથી'))
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 90),
                        children: _items(list, cats, base),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
