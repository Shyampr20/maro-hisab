import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class BudgetPage extends StatelessWidget {
  const BudgetPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('બજેટ અને બચત'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [Tab(child: Text('માસિક બજેટ')), Tab(child: Text('બચત લક્ષ્ય'))],
          ),
        ),
        body: const TabBarView(children: [_BudgetTab(), _GoalsTab()]),
      ),
    );
  }
}

// ======================= Monthly budget =======================
class _BudgetTab extends ConsumerStatefulWidget {
  const _BudgetTab();
  @override
  ConsumerState<_BudgetTab> createState() => _BudgetTabState();
}

class _BudgetTabState extends ConsumerState<_BudgetTab> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int d) => setState(() => _month = DateTime(_month.year, _month.month + d));

  Future<void> _dialog(List<Category> cats, String month, {Budget? existing}) async {
    final amount = TextEditingController(text: existing == null ? '' : existing.amount.toString());
    final options = <String, String>{
      '': 'કુલ માસિક ખર્ચ',
      for (final c in cats.where((c) => c.type == 'expense')) c.id: c.name,
    };
    String catId = existing?.categoryId ?? '';
    if (!options.containsKey(catId)) catId = '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('માસિક બજેટ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropField<String>(
                label: 'કેટેગરી',
                value: catId,
                items: options,
                onChanged: (v) => setS(() => catId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  label: Text('બજેટ રકમ'),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('રદ')),
            FilledButton(
              onPressed: () async {
                final v = double.tryParse(amount.text.trim());
                if (v == null || v <= 0) return;
                await Repo.i.saveBudget(month: month, categoryId: catId, amount: v);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('સાચવો'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = ref.watch(baseProvider);
    final key = Fmt.monthKey(_month);
    final budgets = ref.watch(budgetsProvider(key)).valueOrNull ?? <Budget>[];
    final txs = ref.watch(txRangeProvider(monthRange(_month))).valueOrNull ?? <TxItem>[];
    final cats = ref.watch(categoriesProvider).valueOrNull ?? <Category>[];
    final catMap = {for (final c in cats) c.id: c};

    final spent = <String, double>{};
    double totalSpent = 0;
    for (final t in txs) {
      if (t.isIncome) continue;
      totalSpent += t.amountBase;
      spent[t.categoryId] = (spent[t.categoryId] ?? 0) + t.amountBase;
    }
    final sorted = [...budgets]..sort((a, b) => a.categoryId.compareTo(b.categoryId));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PeriodBar(label: Fmt.month(_month), onPrev: () => _shift(-1), onNext: () => _shift(1)),
        FilledButton.icon(
          onPressed: () => _dialog(cats, key),
          icon: const Icon(Icons.add),
          label: const Text('બજેટ ઉમેરો'),
        ),
        const SizedBox(height: 8),
        if (sorted.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('આ મહિના માટે કોઈ બજેટ નથી')),
          ),
        for (final b in sorted)
          _row(
            b,
            b.categoryId.isEmpty ? 'કુલ માસિક ખર્ચ' : (catMap[b.categoryId]?.name ?? '—'),
            b.categoryId.isEmpty ? totalSpent : (spent[b.categoryId] ?? 0),
            base,
            key,
            cats,
          ),
      ],
    );
  }

  Widget _row(Budget b, String name, double used, String base, String key, List<Category> cats) {
    final ratio = b.amount <= 0 ? 0.0 : used / b.amount;
    final over = ratio > 1;
    return Card(
      child: ListTile(
        onTap: () => _dialog(cats, key, existing: b),
        title: Text(name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              minHeight: 8,
              color: over ? AppTheme.expenseRed : AppTheme.primaryGreen,
              backgroundColor: Colors.grey.shade200,
            ),
            const SizedBox(height: 4),
            Text('ખર્ચ ${Fmt.money(used, base)} / બજેટ ${Fmt.money(b.amount, base)}'
                '${over ? '  ⚠ વધુ' : ''}'),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirm(context, 'આ બજેટ કાઢી નાખવું?')) {
              await Repo.i.remove('budgets', b.id);
            }
          },
        ),
      ),
    );
  }
}

// ======================= Savings goals =======================
class _GoalsTab extends ConsumerWidget {
  const _GoalsTab();

  Future<void> _goalDialog(BuildContext context, {Goal? g}) async {
    final name = TextEditingController(text: g?.name ?? '');
    final target = TextEditingController(text: g == null ? '' : g.target.toString());
    final saved = TextEditingController(text: g == null ? '0' : g.saved.toString());
    DateTime? deadline = g?.deadline;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(g == null ? 'નવો બચત લક્ષ્ય' : 'લક્ષ્ય સુધારો'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(label: Text('લક્ષ્યનું નામ'), border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: target,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(label: Text('લક્ષ્ય રકમ'), border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: saved,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(label: Text('અત્યાર સુધી બચત'), border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: deadline ?? DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (d != null) setS(() => deadline = d);
                        },
                        icon: const Icon(Icons.event),
                        label: Text(deadline == null ? 'છેલ્લી તારીખ' : Fmt.date(deadline!)),
                      ),
                    ),
                    if (deadline != null)
                      IconButton(
                        onPressed: () => setS(() => deadline = null),
                        icon: const Icon(Icons.clear),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('રદ')),
            FilledButton(
              onPressed: () async {
                final t = double.tryParse(target.text.trim());
                final s = double.tryParse(saved.text.trim()) ?? 0;
                if (name.text.trim().isEmpty || t == null || t <= 0) return;
                await Repo.i.saveGoal(
                  id: g?.id,
                  name: name.text.trim(),
                  target: t,
                  saved: s,
                  deadline: deadline,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('સાચવો'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addMoney(BuildContext context, Goal g) async {
    final amount = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(g.name),
        content: TextField(
          controller: amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(label: Text('ઉમેરવાની રકમ'), border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('રદ')),
          FilledButton(
            onPressed: () async {
              final v = double.tryParse(amount.text.trim());
              if (v == null || v == 0) return;
              await Repo.i.saveGoal(
                id: g.id,
                name: g.name,
                target: g.target,
                saved: g.saved + v,
                deadline: g.deadline,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ઉમેરો'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = ref.watch(baseProvider);
    final goals = ref.watch(goalsProvider).valueOrNull ?? <Goal>[];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: () => _goalDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('નવો લક્ષ્ય ઉમેરો'),
        ),
        const SizedBox(height: 8),
        if (goals.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('હજી કોઈ બચત લક્ષ્ય નથી')),
          ),
        for (final g in goals)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(g.name,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                      IconButton(
                        onPressed: () => _goalDialog(context, g: g),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: () async {
                          if (await confirm(context, 'આ લક્ષ્ય કાઢી નાખવું?')) {
                            await Repo.i.remove('goals', g.id);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  LinearProgressIndicator(
                    value: (g.target <= 0 ? 0.0 : g.saved / g.target).clamp(0.0, 1.0).toDouble(),
                    minHeight: 10,
                    color: AppTheme.primaryGreen,
                    backgroundColor: Colors.grey.shade200,
                  ),
                  const SizedBox(height: 6),
                  Text('${Fmt.money(g.saved, base)} / ${Fmt.money(g.target, base)}'
                      '  (${g.target <= 0 ? 0 : (g.saved / g.target * 100).clamp(0, 999).toStringAsFixed(0)}%)'),
                  if (g.deadline != null) Text('છેલ્લી તારીખ: ${Fmt.date(g.deadline!)}'),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _addMoney(context, g),
                      icon: const Icon(Icons.savings_outlined),
                      label: const Text('રકમ ઉમેરો'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
