import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirm(BuildContext context, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ના')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('હા')),
      ],
    ),
  );
  return r ?? false;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
        child: Text(text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );
}

class PeriodBar extends StatelessWidget {
  const PeriodBar({super.key, required this.label, required this.onPrev, required this.onNext});
  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
          Flexible(
            child: Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
        ],
      );
}

class DropField<T> extends StatelessWidget {
  const DropField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String label;
  final T? value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        label: Text(label),
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          hint: const Text('પસંદ કરો'),
          items: [
            for (final e in items.entries)
              DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });
  final String label;
  final String amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 6),
            Text(label),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(amount,
                  style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

class TxTile extends StatelessWidget {
  const TxTile({super.key, required this.tx, required this.cat, required this.base, this.onTap});
  final TxItem tx;
  final Category? cat;
  final String base;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = tx.isIncome ? AppTheme.primaryGreen : AppTheme.expenseRed;
    final sign = tx.isIncome ? '+' : '-';
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: Color(cat?.color ?? 0xFF757575).withOpacity(0.18),
        child: Icon(tx.isIncome ? Icons.south_west : Icons.north_east, color: color),
      ),
      title: Text(cat?.name ?? '—'),
      subtitle: Text(tx.note.isEmpty ? Fmt.date(tx.date) : '${Fmt.date(tx.date)} • ${tx.note}'),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('$sign ${Fmt.money(tx.amountBase, base)}',
              style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          if (tx.currency != base)
            Text(Fmt.money(tx.amount, tx.currency),
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }
}
