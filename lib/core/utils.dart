import 'package:intl/intl.dart';

import '../data/currency.dart';
import 'i18n/translations.dart';

typedef Range = (DateTime, DateTime);

Range monthRange(DateTime m) =>
    (DateTime(m.year, m.month), DateTime(m.year, m.month + 1));

Range dayRange(DateTime d) =>
    (DateTime(d.year, d.month, d.day), DateTime(d.year, d.month, d.day + 1));

Range weekRange(DateTime d) {
  final s = DateTime(d.year, d.month, d.day - (d.weekday - 1));
  return (s, DateTime(s.year, s.month, s.day + 7));
}

int dayIndex(DateTime from, DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return (day.difference(from).inHours / 24).round();
}

class Fmt {
  Fmt._();
  static final NumberFormat _n = NumberFormat('#,##0.00');

  static String money(double v, String code) => '${Cur.symbolOf(code)} ${_n.format(v)}';
  static String date(DateTime d) => DateFormat('d MMM y', L.current).format(d);
  static String month(DateTime d) => DateFormat('MMMM y', L.current).format(d);
  static String dateTime(DateTime d) => DateFormat('d MMM y, HH:mm', L.current).format(d);
  static String monthKey(DateTime d) => DateFormat('yyyy-MM').format(d);
  static String iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
}
