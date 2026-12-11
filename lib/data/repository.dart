import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'currency.dart';
import 'db.dart';
import 'models.dart';
import 'settings.dart';

class Repo {
  Repo._();
  static final Repo i = Repo._();

  /// Called after every local change (refresh UI + trigger sync).
  void Function()? onChanged;

  final Uuid _uuid = const Uuid();
  int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<void> _put(String table, Map<String, Object?> v) async {
    final db = await AppDb.get();
    v['updated_at'] = _now();
    v['deleted'] = 0;
    await db.insert(table, v, conflictAlgorithm: ConflictAlgorithm.replace);
    onChanged?.call();
  }

  /// Soft delete (so deletions can be synced).
  Future<void> remove(String table, String id) async {
    final db = await AppDb.get();
    await db.update(table, {'deleted': 1, 'updated_at': _now()},
        where: 'id = ?', whereArgs: [id]);
    onChanged?.call();
  }

  // ---------- accounts ----------
  Future<List<Account>> accounts() async {
    final db = await AppDb.get();
    final rows = await db.query('accounts', where: 'deleted = 0', orderBy: 'name');
    return rows.map(Account.fromMap).toList();
  }

  Future<void> saveAccount({
    String? id,
    required String name,
    required String type,
    required double opening,
    required String currency,
  }) =>
      _put('accounts', {
        'id': id ?? _uuid.v4(),
        'name': name,
        'type': type,
        'opening': opening,
        'currency': currency,
      });

  // ---------- categories ----------
  Future<List<Category>> categories() async {
    final db = await AppDb.get();
    final rows =
        await db.query('categories', where: 'deleted = 0', orderBy: 'type, name');
    return rows.map(Category.fromMap).toList();
  }

  Future<void> saveCategory({
    String? id,
    required String name,
    required String type,
    required int color,
  }) =>
      _put('categories', {
        'id': id ?? _uuid.v4(),
        'name': name,
        'type': type,
        'color': color,
      });

  // ---------- transactions ----------
  Future<List<TxItem>> txs(DateTime from, DateTime to) async {
    final db = await AppDb.get();
    final rows = await db.query(
      'transactions',
      where: 'deleted = 0 AND date >= ? AND date < ?',
      whereArgs: [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
      orderBy: 'date DESC, updated_at DESC',
    );
    return rows.map(TxItem.fromMap).toList();
  }

  Future<void> saveTx(TxItem t) => _put('transactions', {
        'id': t.id ?? _uuid.v4(),
        'type': t.type,
        'amount': t.amount,
        'currency': t.currency,
        'rate': t.rate,
        'amount_base': t.amount * t.rate,
        'account_id': t.accountId,
        'category_id': t.categoryId,
        'note': t.note,
        'date': t.date.millisecondsSinceEpoch,
      });

  /// Recomputes every transaction in a new base currency.
  Future<void> rebase(String newBase) async {
    final db = await AppDb.get();
    final rows = await db.query('transactions');
    final batch = db.batch();
    final now = _now();
    for (final r in rows) {
      final rate = Rates.rate(r['currency'] as String, newBase);
      final amt = (r['amount'] as num).toDouble();
      batch.update(
        'transactions',
        {'rate': rate, 'amount_base': amt * rate, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [r['id']],
      );
    }
    await batch.commit(noResult: true);
    onChanged?.call();
  }

  /// Balance of each account, expressed in the base currency.
  Future<Map<String, double>> balances() async {
    final base = Settings.baseCurrency;
    final db = await AppDb.get();
    final accs = await accounts();
    final rows = await db.rawQuery(
        'SELECT account_id, type, SUM(amount_base) AS s FROM transactions WHERE deleted = 0 GROUP BY account_id, type');
    final map = <String, double>{
      for (final a in accs) a.id: Rates.convert(a.opening, a.currency, base),
    };
    for (final r in rows) {
      final id = r['account_id'] as String?;
      if (id == null || !map.containsKey(id)) continue;
      final s = (r['s'] as num?)?.toDouble() ?? 0.0;
      map[id] = map[id]! + (r['type'] == 'income' ? s : -s);
    }
    return map;
  }

  // ---------- budgets ----------
  Future<List<Budget>> budgets(String month) async {
    final db = await AppDb.get();
    final rows = await db.query('budgets',
        where: 'deleted = 0 AND month = ?', whereArgs: [month]);
    return rows.map(Budget.fromMap).toList();
  }

  Future<void> saveBudget({
    required String month,
    required String categoryId,
    required double amount,
  }) =>
      _put('budgets', {
        'id': 'b_${month}_$categoryId',
        'category_id': categoryId,
        'month': month,
        'amount': amount,
      });

  // ---------- goals ----------
  Future<List<Goal>> goals() async {
    final db = await AppDb.get();
    final rows = await db.query('goals', where: 'deleted = 0', orderBy: 'name');
    return rows.map(Goal.fromMap).toList();
  }

  Future<void> saveGoal({
    String? id,
    required String name,
    required double target,
    required double saved,
    DateTime? deadline,
  }) =>
      _put('goals', {
        'id': id ?? _uuid.v4(),
        'name': name,
        'target': target,
        'saved': saved,
        'deadline': deadline?.millisecondsSinceEpoch,
      });
}
