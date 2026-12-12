import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils.dart';
import '../../data/currency.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/settings.dart';
import '../../providers.dart';
import '../common/widgets.dart';

Future<void> showAccountDialog(BuildContext context, {Account? account}) async {
  final name = TextEditingController(text: account?.name ?? '');
  final opening = TextEditingController(text: account == null ? '0' : account.opening.toString());
  String type = account?.type ?? 'cash';
  String cur = account?.currency ?? Settings.baseCurrency;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text(account == null ? 'નવું ખાતું' : 'ખાતું સુધારો'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(label: Text('નામ'), border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropField<String>(
                label: 'પ્રકાર',
                value: type,
                items: const {'cash': 'રોકડ', 'bank': 'બેંક', 'upi': 'UPI'},
                onChanged: (v) => setS(() => type = v),
              ),
              const SizedBox(height: 12),
              DropField<String>(
                label: 'ચલણ',
                value: cur,
                items: Cur.options,
                onChanged: (v) => setS(() => cur = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: opening,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: const InputDecoration(
                  label: Text('શરૂઆતનું બેલેન્સ'),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('રદ')),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              await Repo.i.saveAccount(
                id: account?.id,
                name: name.text.trim(),
                type: type,
                opening: double.tryParse(opening.text.trim()) ?? 0,
                currency: cur,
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

class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = ref.watch(baseProvider);
    final accounts = ref.watch(accountsProvider).valueOrNull ?? <Account>[];
    final balances = ref.watch(balancesProvider).valueOrNull ?? <String, double>{};
    return Scaffold(
      appBar: AppBar(title: const Text('ખાતાં (Cash / Bank / UPI)')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showAccountDialog(context),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          for (final a in accounts)
            ListTile(
              onTap: () => showAccountDialog(context, account: a),
              leading: Icon(
                a.type == 'bank'
                    ? Icons.account_balance
                    : (a.type == 'upi' ? Icons.qr_code_2 : Icons.payments_outlined),
                color: AppTheme.primaryGreen,
              ),
              title: Text(a.name),
              subtitle: Text('${Account.typeLabel(a.type)} • ${a.currency}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Fmt.money(balances[a.id] ?? 0, base),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await confirm(context, '${a.name}: ખાતું કાઢી નાખવું?')) {
                        await Repo.i.remove('accounts', a.id);
                      }
                    },
                  ),
                ],
              ),
            ),
          if (accounts.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('કોઈ ખાતું નથી'))),
        ],
      ),
    );
  }
}
