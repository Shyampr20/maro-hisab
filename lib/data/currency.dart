import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

import 'db.dart';
import 'settings.dart';

class Cur {
  const Cur(this.code, this.name, this.symbol);
  final String code;
  final String name;
  final String symbol;

  static const List<Cur> list = [
    Cur('INR', 'Indian Rupee', '₹'),
    Cur('USD', 'US Dollar', '\$'),
    Cur('EUR', 'Euro', '€'),
    Cur('GBP', 'British Pound', '£'),
    Cur('AED', 'UAE Dirham', 'AED'),
    Cur('CAD', 'Canadian Dollar', 'CA\$'),
    Cur('AUD', 'Australian Dollar', 'A\$'),
    Cur('JPY', 'Japanese Yen', '¥'),
  ];

  static String symbolOf(String code) {
    for (final c in list) {
      if (c.code == code) return c.symbol;
    }
    return code;
  }

  static Map<String, String> get options => {
        for (final c in list) c.code: '${c.code} – ${c.name}',
      };
}

/// Exchange rates, stored relative to USD (1 USD = rate units).
class Rates {
  Rates._();

  static final Map<String, double> usd = {
    'USD': 1.0,
    'INR': 83.5,
    'EUR': 0.92,
    'GBP': 0.79,
    'AED': 3.6725,
    'CAD': 1.37,
    'AUD': 1.52,
    'JPY': 150.0,
  };

  static Future<void> load() async {
    final db = await AppDb.get();
    final rows = await db.query('rates');
    for (final r in rows) {
      usd[r['code'] as String] = (r['rate'] as num).toDouble();
    }
  }

  static double convert(double amount, String from, String to) {
    if (from == to) return amount;
    final f = usd[from] ?? 1.0;
    final t = usd[to] ?? 1.0;
    return amount / f * t;
  }

  static double rate(String from, String to) => convert(1.0, from, to);

  /// Downloads the latest rates. Returns false when offline / failed.
  static Future<bool> refresh() async {
    try {
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return false;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final rates = data['rates'] as Map<String, dynamic>;
      final db = await AppDb.get();
      for (final c in Cur.list) {
        final v = rates[c.code];
        if (v is num) {
          usd[c.code] = v.toDouble();
          await db.insert('rates', {'code': c.code, 'rate': v.toDouble()},
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      Settings.ratesUpdated = DateTime.now().millisecondsSinceEpoch;
      return true;
    } catch (_) {
      return false;
    }
  }
}
