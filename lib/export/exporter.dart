import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:excel/excel.dart' as xl;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../core/i18n/translations.dart';
import '../core/utils.dart';
import '../data/models.dart';

class ReportData {
  const ReportData({
    required this.title,
    required this.subtitle,
    required this.base,
    required this.income,
    required this.expense,
    required this.txs,
    required this.cats,
    required this.accs,
    required this.catTotals,
    required this.lang,
  });
  final String title;
  final String subtitle;
  final String base;
  final double income;
  final double expense;
  final List<TxItem> txs;
  final Map<String, Category> cats;
  final Map<String, Account> accs;
  final List<(String, double)> catTotals;
  final String lang;
}

class _Line {
  const _Line(this.kind, this.cells);
  final int kind; // 0 section, 1 key/value, 2 table header, 3 table row
  final List<String> cells;
}

class Exporter {
  Exporter._();

  static String _stamp() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}${two(n.second)}';
  }

  // ------------------------------ Excel ------------------------------
  static Future<void> excel(ReportData d) async {
    final ex = xl.Excel.createExcel();
    String tr(String s) => L.tr(s, d.lang);
    ex.rename('Sheet1', 'Transactions');
    final s = ex['Transactions'];
    s.appendRow([
      xl.TextCellValue('Date'),
      xl.TextCellValue('Type'),
      xl.TextCellValue('Category'),
      xl.TextCellValue('Account'),
      xl.TextCellValue('Note'),
      xl.TextCellValue('Currency'),
      xl.TextCellValue('Amount'),
      xl.TextCellValue('Rate'),
      xl.TextCellValue('Amount (${d.base})'),
    ]);
    for (final t in d.txs) {
      s.appendRow([
        xl.TextCellValue(Fmt.iso(t.date)),
        xl.TextCellValue(tr(t.isIncome ? 'આવક' : 'ખર્ચ')),
        xl.TextCellValue(tr(d.cats[t.categoryId]?.name ?? '-')),
        xl.TextCellValue(tr(d.accs[t.accountId]?.name ?? '-')),
        xl.TextCellValue(t.note),
        xl.TextCellValue(t.currency),
        xl.DoubleCellValue(t.amount),
        xl.DoubleCellValue(t.rate),
        xl.DoubleCellValue(t.amountBase),
      ]);
    }
    final sm = ex['Summary'];
    sm.appendRow([xl.TextCellValue(tr(d.title))]);
    sm.appendRow([xl.TextCellValue(d.subtitle)]);
    sm.appendRow([xl.TextCellValue('Income (${d.base})'), xl.DoubleCellValue(d.income)]);
    sm.appendRow([xl.TextCellValue('Expense (${d.base})'), xl.DoubleCellValue(d.expense)]);
    sm.appendRow([xl.TextCellValue('Savings (${d.base})'), xl.DoubleCellValue(d.income - d.expense)]);
    sm.appendRow([xl.TextCellValue('')]);
    sm.appendRow([xl.TextCellValue('Category'), xl.TextCellValue('Expense (${d.base})')]);
    for (final e in d.catTotals) {
      sm.appendRow([xl.TextCellValue(tr(e.$1)), xl.DoubleCellValue(e.$2)]);
    }

    final bytes = ex.encode();
    if (bytes == null) throw Exception('Excel ફાઇલ બનાવી શકાઈ નથી');
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/Maro_Hisab_${_stamp()}.xlsx');
    await f.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(f.path)], text: d.title);
  }

  // ------------------------------- PDF -------------------------------
  // Pages are drawn with Flutter's text engine (correct Gujarati shaping)
  // and embedded in the PDF as images.
  static String _lang = 'gu';
  static const double _w = 1240, _h = 1754, _rowH = 54;
  static const List<double> _colX = [70, 240, 470, 700];
  static const List<double> _colW = [160, 220, 220, 250];

  static Future<void> pdf(ReportData d) async {
    _lang = d.lang;
    final lines = <_Line>[
      const _Line(0, ['સારાંશ']),
      _Line(1, ['કુલ આવક', Fmt.money(d.income, d.base)]),
      _Line(1, ['કુલ ખર્ચ', Fmt.money(d.expense, d.base)]),
      _Line(1, ['બચત', Fmt.money(d.income - d.expense, d.base)]),
    ];
    if (d.catTotals.isNotEmpty) {
      lines.add(const _Line(0, ['કેટેગરી મુજબ ખર્ચ']));
      for (final e in d.catTotals) {
        lines.add(_Line(1, [e.$1, Fmt.money(e.$2, d.base)]));
      }
    }
    lines.add(const _Line(0, ['વ્યવહારો']));
    const header = _Line(2, ['તારીખ', 'કેટેગરી', 'ખાતું', 'નોંધ', 'રકમ']);
    lines.add(header);
    for (final t in d.txs) {
      lines.add(_Line(3, [
        Fmt.date(t.date),
        d.cats[t.categoryId]?.name ?? '-',
        d.accs[t.accountId]?.name ?? '-',
        t.note,
        '${t.isIncome ? '+' : '-'} ${Fmt.money(t.amountBase, d.base)}',
      ]));
    }

    final perPage = ((_h - 190 - 90) / _rowH).floor();
    final pages = <List<_Line>>[];
    for (var i = 0; i < lines.length; i += perPage) {
      final chunk = lines.skip(i).take(perPage).toList();
      if (i > 0 && chunk.isNotEmpty && chunk.first.kind == 3) {
        chunk.insert(0, header);
      }
      pages.add(chunk);
    }

    final doc = pw.Document();
    for (var i = 0; i < pages.length; i++) {
      final png = await _renderPage(d.title, d.subtitle, pages[i], i + 1, pages.length);
      final img = pw.MemoryImage(png);
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (pw.Context ctx) => pw.Image(img, fit: pw.BoxFit.fill),
      ));
    }
    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/Maro_Hisab_${_stamp()}.pdf');
    await f.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(f.path, mimeType: 'application/pdf')], text: d.title);
  }

  static void _text(Canvas c, String s, double x, double y, double size, Color color,
      {bool bold = false, double? maxW, bool right = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: L.tr(s, _lang),
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    );
    tp.layout(maxWidth: maxW ?? (_w - x - 70));
    tp.paint(c, Offset(right ? x - tp.width : x, y));
  }

  static Future<Uint8List> _renderPage(
      String heading, String sub, List<_Line> lines, int page, int pages) async {
    const green = Color(0xFF16834A);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, const Rect.fromLTWH(0, 0, _w, _h));
    c.drawRect(const Rect.fromLTWH(0, 0, _w, _h), Paint()..color = Colors.white);
    c.drawRect(const Rect.fromLTWH(0, 0, _w, 150), Paint()..color = green);
    _text(c, heading, 70, 30, 52, Colors.white, bold: true);
    _text(c, sub, 70, 95, 30, Colors.white70);

    double y = 190;
    for (final l in lines) {
      switch (l.kind) {
        case 0:
          _text(c, l.cells[0], 70, y + 6, 32, green, bold: true);
          c.drawLine(Offset(70, y + _rowH - 4), Offset(_w - 70, y + _rowH - 4),
              Paint()..color = green..strokeWidth = 2);
          break;
        case 1:
          _text(c, l.cells[0], 70, y + 10, 28, Colors.black87, maxW: 700);
          _text(c, l.cells[1], _w - 70, y + 10, 28, Colors.black87, bold: true, right: true, maxW: 400);
          break;
        case 2:
          c.drawRect(Rect.fromLTWH(70, y, _w - 140, _rowH - 6),
              Paint()..color = const Color(0xFFE8F5E9));
          for (var i = 0; i < 4; i++) {
            _text(c, l.cells[i], _colX[i], y + 10, 26, green, bold: true, maxW: _colW[i]);
          }
          _text(c, l.cells[4], _w - 70, y + 10, 26, green, bold: true, right: true, maxW: 250);
          break;
        default:
          for (var i = 0; i < 4; i++) {
            _text(c, l.cells[i], _colX[i], y + 10, 25, Colors.black87, maxW: _colW[i]);
          }
          _text(c, l.cells[4], _w - 70, y + 10, 25, Colors.black87, right: true, maxW: 250);
          c.drawLine(Offset(70, y + _rowH - 4), Offset(_w - 70, y + _rowH - 4),
              Paint()..color = Colors.black12..strokeWidth = 1);
      }
      y += _rowH;
    }
    _text(c, '$page / $pages', _w / 2 + 20, _h - 70, 24, Colors.black45, right: true);

    final img = await rec.endRecording().toImage(_w.toInt(), _h.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }
}
