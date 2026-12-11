class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.opening,
    required this.currency,
  });
  final String id;
  final String name;
  final String type; // cash | bank | upi
  final double opening;
  final String currency;

  factory Account.fromMap(Map<String, Object?> m) => Account(
        id: m['id'] as String,
        name: m['name'] as String,
        type: m['type'] as String,
        opening: (m['opening'] as num).toDouble(),
        currency: m['currency'] as String,
      );

  static String typeLabel(String t) =>
      t == 'bank' ? 'બેંક' : (t == 'upi' ? 'UPI' : 'રોકડ');
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.color,
  });
  final String id;
  final String name;
  final String type; // income | expense
  final int color;

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as String,
        name: m['name'] as String,
        type: m['type'] as String,
        color: (m['color'] as num).toInt(),
      );
}

class TxItem {
  const TxItem({
    this.id,
    required this.type,
    required this.amount,
    required this.currency,
    required this.rate,
    required this.accountId,
    required this.categoryId,
    required this.note,
    required this.date,
  });
  final String? id;
  final String type; // income | expense
  final double amount; // in original currency
  final String currency;
  final double rate; // original -> base currency
  final String accountId;
  final String categoryId;
  final String note;
  final DateTime date;

  double get amountBase => amount * rate;
  bool get isIncome => type == 'income';

  factory TxItem.fromMap(Map<String, Object?> m) => TxItem(
        id: m['id'] as String,
        type: m['type'] as String,
        amount: (m['amount'] as num).toDouble(),
        currency: m['currency'] as String,
        rate: (m['rate'] as num).toDouble(),
        accountId: m['account_id'] as String,
        categoryId: m['category_id'] as String,
        note: (m['note'] as String?) ?? '',
        date: DateTime.fromMillisecondsSinceEpoch((m['date'] as num).toInt()),
      );
}

class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.month,
    required this.amount,
  });
  final String id;
  final String categoryId; // '' = overall monthly budget
  final String month; // yyyy-MM
  final double amount;

  factory Budget.fromMap(Map<String, Object?> m) => Budget(
        id: m['id'] as String,
        categoryId: m['category_id'] as String,
        month: m['month'] as String,
        amount: (m['amount'] as num).toDouble(),
      );
}

class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.target,
    required this.saved,
    this.deadline,
  });
  final String id;
  final String name;
  final double target;
  final double saved;
  final DateTime? deadline;

  factory Goal.fromMap(Map<String, Object?> m) => Goal(
        id: m['id'] as String,
        name: m['name'] as String,
        target: (m['target'] as num).toDouble(),
        saved: (m['saved'] as num).toDouble(),
        deadline: m['deadline'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch((m['deadline'] as num).toInt()),
      );
}
