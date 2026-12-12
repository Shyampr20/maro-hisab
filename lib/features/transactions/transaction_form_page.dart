import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils.dart';
import '../../data/currency.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/settings.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class TransactionFormPage extends ConsumerStatefulWidget {
  const TransactionFormPage({super.key, this.tx});
  final TxItem? tx;
  @override
  ConsumerState<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends ConsumerState<TransactionFormPage> {
  final _amount = TextEditingController();
  final _rate = TextEditingController(text: '1');
  final _note = TextEditingController();
  String _type = 'expense';
  String? _accountId;
  String? _categoryId;
  String _currency = Settings.baseCurrency;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    final t = widget.tx;
    if (t != null) {
      _type = t.type;
      _accountId = t.accountId;
      _categoryId = t.categoryId;
      _currency = t.currency;
      _date = t.date;
      _amount.text = t.amount.toString();
      _rate.text = t.rate.toString();
      _note.text = t.note;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _rate.dispose();
    _note.dispose();
    super.dispose();
  }

  void _setCurrency(String c) {
    final base = ref.read(baseProvider);
    setState(() {
      _currency = c;
      _rate.text = c == base ? '1' : Rates.rate(c, base).toStringAsFixed(4);
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final base = ref.read(baseProvider);
    final accs = ref.read(accountsProvider).valueOrNull ?? <Account>[];
    final cats = (ref.read(categoriesProvider).valueOrNull ?? <Category>[])
        .where((c) => c.type == _type)
        .toList();
    final amt = double.tryParse(_amount.text.trim());
    if (amt == null || amt <= 0) {
      toast(context, 'સાચી રકમ લખો');
      return;
    }
    final accId = accs.any((a) => a.id == _accountId)
        ? _accountId
        : (accs.isEmpty ? null : accs.first.id);
    final catId = cats.any((c) => c.id == _categoryId) ? _categoryId : null;
    if (accId == null || catId == null) {
      toast(context, 'ખાતું અને કેટેગરી પસંદ કરો');
      return;
    }
    final rate = _currency == base ? 1.0 : (double.tryParse(_rate.text.trim()) ?? 1.0);
    await Repo.i.saveTx(TxItem(
      id: widget.tx?.id,
      type: _type,
      amount: amt,
      currency: _currency,
      rate: rate,
      accountId: accId,
      categoryId: catId,
      note: _note.text.trim(),
      date: _date,
    ));
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    if (await confirm(context, 'આ વ્યવહાર કાઢી નાખવો?')) {
      await Repo.i.remove('transactions', widget.tx!.id!);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ref.watch(baseProvider);
    final accs = ref.watch(accountsProvider).valueOrNull ?? <Account>[];
    final cats = (ref.watch(categoriesProvider).valueOrNull ?? <Category>[])
        .where((c) => c.type == _type)
        .toList();
    final accValue = accs.any((a) => a.id == _accountId)
        ? _accountId
        : (accs.isEmpty ? null : accs.first.id);
    final catValue = cats.any((c) => c.id == _categoryId) ? _categoryId : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tx == null ? 'નવો વ્યવહાર' : 'વ્યવહાર સુધારો'),
        actions: [
          if (widget.tx != null)
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment(value: 'expense', label: Text('ખર્ચ'), icon: Icon(Icons.north_east)),
              ButtonSegment(value: 'income', label: Text('આવક'), icon: Icon(Icons.south_west)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _categoryId = null;
            }),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    label: Text('રકમ'),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropField<String>(
                  label: 'ચલણ',
                  value: _currency,
                  items: {for (final c in Cur.list) c.code: c.code},
                  onChanged: _setCurrency,
                ),
              ),
            ],
          ),
          if (_currency != base) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                label: Text('વિનિમય દર (1 $_currency = ? $base)'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropField<String>(
            label: 'ખાતું',
            value: accValue,
            items: {for (final a in accs) a.id: '${a.name} (${Account.typeLabel(a.type)})'},
            onChanged: (v) => setState(() => _accountId = v),
          ),
          const SizedBox(height: 12),
          DropField<String>(
            label: 'કેટેગરી',
            value: catValue,
            items: {for (final c in cats) c.id: c.name},
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(Fmt.date(_date)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(
              label: Text('નોંધ (વૈકલ્પિક)'),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('સાચવો', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
