import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/translations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../export/exporter.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String _mode = 'month';
  DateTime _anchor = DateTime.now();

  Range get _range =>
      _mode == 'day' ? dayRange(_anchor) : (_mode == 'week' ? weekRange(_anchor) : monthRange(_anchor));

  String get _label {
    final r = _range;
    if (_mode == 'day') return Fmt.date(_anchor);
    if (_mode == 'week') {
      return '${Fmt.date(r.$1)} – ${Fmt.date(r.$2.subtract(const Duration(days: 1)))}';
    }
    return Fmt.month(_anchor);
  }

  void _shift(int dir) {
    setState(() {
      final a = _anchor;
      if (_mode == 'day') {
        _anchor = DateTime(a.year, a.month, a.day + dir);
      } else if (_mode == 'week') {
        _anchor = DateTime(a.year, a.month, a.day + 7 * dir);
      } else {
        _anchor = DateTime(a.year, a.month + dir, 1);
      }
    });
  }

  Future<void> _export(bool pdf, ReportData data) async {
    try {
      if (pdf) {
        await Exporter.pdf(data);
      } else {
        await Exporter.excel(data);
      }
    } catch (e) {
      if (mounted) toast(context, 'Export થઈ શક્યું નહીં: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ref.watch(baseProvider);
    final range = _range;
    final txs = ref.watch(txRangeProvider(range)).valueOrNull ?? <TxItem>[];
    final cats = {
      for (final c in ref.watch(categoriesProvider).valueOrNull ?? <Category>[]) c.id: c,
    };
    final accs = {
      for (final a in ref.watch(accountsProvider).valueOrNull ?? <Account>[]) a.id: a,
    };

    double inc = 0, exp = 0;
    final byCat = <String, double>{};
    final days = (range.$2.difference(range.$1).inHours / 24).round();
    final incB = List<double>.filled(days, 0);
    final expB = List<double>.filled(days, 0);
    for (final t in txs) {
      final di = dayIndex(range.$1, t.date);
      final ok = di >= 0 && di < days;
      if (t.isIncome) {
        inc += t.amountBase;
        if (ok) incB[di] += t.amountBase;
      } else {
        exp += t.amountBase;
        byCat[t.categoryId] = (byCat[t.categoryId] ?? 0) + t.amountBase;
        if (ok) expB[di] += t.amountBase;
      }
    }
    final catList = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final data = ReportData(
      lang: L.current,
      title: 'મારો હિસાબ – રિપોર્ટ',
      subtitle: _label,
      base: base,
      income: inc,
      expense: exp,
      txs: txs,
      cats: cats,
      accs: accs,
      catTotals: [for (final e in catList) (cats[e.key]?.name ?? '—', e.value)],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('રિપોર્ટ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment(value: 'day', label: Text('દૈનિક')),
              ButtonSegment(value: 'week', label: Text('સાપ્તાહિક')),
              ButtonSegment(value: 'month', label: Text('માસિક')),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          PeriodBar(label: _label, onPrev: () => _shift(-1), onNext: () => _shift(1)),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'આવક',
                  amount: Fmt.money(inc, base),
                  icon: Icons.south_west,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  label: 'ખર્ચ',
                  amount: Fmt.money(exp, base),
                  icon: Icons.north_east,
                  color: AppTheme.expenseRed,
                ),
              ),
            ],
          ),
          Card(
            child: ListTile(
              title: const Text('બચત (આવક − ખર્ચ)'),
              trailing: Text(
                Fmt.money(inc - exp, base),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: inc - exp >= 0 ? AppTheme.primaryGreen : AppTheme.expenseRed,
                ),
              ),
            ),
          ),
          if (_mode != 'day' && txs.isNotEmpty) ...[
            const SectionTitle('આવક અને ખર્ચ'),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: _mode == 'month' ? 5 : 1,
                        reservedSize: 24,
                        getTitlesWidget: (value, meta) {
                          final dt = DateTime(range.$1.year, range.$1.month, range.$1.day + value.toInt());
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('${dt.day}', style: const TextStyle(fontSize: 11)),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < days; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: incB[i],
                            color: AppTheme.primaryGreen,
                            width: _mode == 'month' ? 3 : 8,
                          ),
                          BarChartRodData(
                            toY: expB[i],
                            color: AppTheme.expenseRed,
                            width: _mode == 'month' ? 3 : 8,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.circle, size: 12, color: AppTheme.primaryGreen),
                SizedBox(width: 4),
                Text('આવક'),
                SizedBox(width: 16),
                Icon(Icons.circle, size: 12, color: AppTheme.expenseRed),
                SizedBox(width: 4),
                Text('ખર્ચ'),
              ],
            ),
          ],
          if (catList.isNotEmpty) ...[
            const SectionTitle('કેટેગરી મુજબ ખર્ચ'),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: [
                    for (final e in catList)
                      PieChartSectionData(
                        value: e.value,
                        color: Color(cats[e.key]?.color ?? 0xFF757575),
                        title: '',
                        radius: 50,
                      ),
                  ],
                ),
              ),
            ),
            for (final e in catList)
              ListTile(
                dense: true,
                leading: Icon(Icons.circle, color: Color(cats[e.key]?.color ?? 0xFF757575)),
                title: Text(cats[e.key]?.name ?? '—'),
                trailing: Text(
                  '${Fmt.money(e.value, base)}  (${exp <= 0 ? 0 : (e.value / exp * 100).toStringAsFixed(0)}%)',
                ),
              ),
          ],
          if (txs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('આ સમયગાળામાં કોઈ વ્યવહાર નથી')),
            ),
          const SectionTitle('Export'),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: txs.isEmpty ? null : () => _export(true, data),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: txs.isEmpty ? null : () => _export(false, data),
                  icon: const Icon(Icons.table_chart),
                  label: const Text('Excel'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
