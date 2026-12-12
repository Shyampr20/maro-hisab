import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils.dart';
import '../../data/currency.dart';
import '../../data/settings.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class RatesPage extends ConsumerStatefulWidget {
  const RatesPage({super.key});
  @override
  ConsumerState<RatesPage> createState() => _RatesPageState();
}

class _RatesPageState extends ConsumerState<RatesPage> {
  bool _busy = false;

  Future<void> _refresh() async {
    setState(() => _busy = true);
    final ok = await Rates.refresh();
    if (!mounted) return;
    setState(() => _busy = false);
    toast(context, ok ? 'દરો અપડેટ થયા' : 'અપડેટ ન થયું (ઇન્ટરનેટ તપાસો)');
  }

  @override
  Widget build(BuildContext context) {
    final base = ref.watch(baseProvider);
    final updated = Settings.ratesUpdated;
    return Scaffold(
      appBar: AppBar(title: const Text('ચલણ વિનિમય દર')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('મુખ્ય ચલણ: $base', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(updated == 0
              ? 'છેલ્લું અપડેટ: હજી નહીં (અંદાજિત દરો વપરાય છે)'
              : 'છેલ્લું અપડેટ: ${Fmt.dateTime(DateTime.fromMillisecondsSinceEpoch(updated))}'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _refresh,
            icon: _busy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            label: const Text('હમણાં દરો અપડેટ કરો'),
          ),
          const SizedBox(height: 12),
          for (final c in Cur.list)
            ListTile(
              title: Text('${c.code} – ${c.name}'),
              trailing: Text(
                c.code == base ? '—' : '1 ${c.code} = ${Rates.rate(c.code, base).toStringAsFixed(4)} $base',
              ),
            ),
        ],
      ),
    );
  }
}
