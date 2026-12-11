import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'settings.dart';

const _seedExpense = [
  ('food', 'ખોરાક', 0xFFEF6C00),
  ('travel', 'મુસાફરી', 0xFF1E88E5),
  ('shop', 'ખરીદી', 0xFF8E24AA),
  ('bill', 'બિલ', 0xFFE53935),
  ('health', 'આરોગ્ય', 0xFF00ACC1),
  ('edu', 'શિક્ષણ', 0xFF3949AB),
  ('fun', 'મનોરંજન', 0xFFFB8C00),
  ('other', 'અન્ય', 0xFF757575),
];

const _seedIncome = [
  ('salary', 'પગાર', 0xFF16834A),
  ('biz', 'વ્યવસાય', 0xFF43A047),
  ('gift', 'ભેટ', 0xFF7CB342),
  ('otherin', 'અન્ય આવક', 0xFF558B2F),
];

class AppDb {
  AppDb._();
  static Database? _db;

  static Future<Database> get() async {
    final existing = _db;
    if (existing != null) return existing;
    final path = p.join(await getDatabasesPath(), 'maro_hisab.db');
    final db = await openDatabase(path, version: 1, onCreate: _create);
    _db = db;
    return db;
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute(
        'CREATE TABLE accounts (id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL, opening REAL NOT NULL DEFAULT 0, currency TEXT NOT NULL, updated_at INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute(
        'CREATE TABLE categories (id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL, color INTEGER NOT NULL, updated_at INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute(
        'CREATE TABLE transactions (id TEXT PRIMARY KEY, type TEXT NOT NULL, amount REAL NOT NULL, currency TEXT NOT NULL, rate REAL NOT NULL, amount_base REAL NOT NULL, account_id TEXT NOT NULL, category_id TEXT NOT NULL, note TEXT, date INTEGER NOT NULL, updated_at INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE INDEX idx_tx_date ON transactions(date)');
    await db.execute(
        'CREATE TABLE budgets (id TEXT PRIMARY KEY, category_id TEXT NOT NULL, month TEXT NOT NULL, amount REAL NOT NULL, updated_at INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute(
        'CREATE TABLE goals (id TEXT PRIMARY KEY, name TEXT NOT NULL, target REAL NOT NULL, saved REAL NOT NULL DEFAULT 0, deadline INTEGER, updated_at INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE rates (code TEXT PRIMARY KEY, rate REAL NOT NULL)');

    final cur = Settings.baseCurrency;
    for (final a in [('cash', 'રોકડ', 'cash'), ('bank', 'બેંક', 'bank'), ('upi', 'UPI', 'upi')]) {
      await db.insert('accounts', {
        'id': 'seed_acc_${a.$1}',
        'name': a.$2,
        'type': a.$3,
        'opening': 0.0,
        'currency': cur,
        'updated_at': 0,
        'deleted': 0,
      });
    }
    for (final c in _seedExpense) {
      await db.insert('categories', {
        'id': 'seed_cat_${c.$1}',
        'name': c.$2,
        'type': 'expense',
        'color': c.$3,
        'updated_at': 0,
        'deleted': 0,
      });
    }
    for (final c in _seedIncome) {
      await db.insert('categories', {
        'id': 'seed_cat_${c.$1}',
        'name': c.$2,
        'type': 'income',
        'color': c.$3,
        'updated_at': 0,
        'deleted': 0,
      });
    }
  }
}
