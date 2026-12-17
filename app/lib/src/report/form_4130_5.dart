// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'actual_use_report.dart';

/// Writes an [ActualUseReport] as a PDF laid out like BLM Form 4130-5,
/// Actual Grazing Use Report: one page per allotment with the dated in/out
/// lines, remarks, and the certification to sign, followed by continuation
/// sheets if needed and an attachment with the AUM calculation.
class Form41305 {
  Form41305({required this.regular, required this.bold});

  /// Builds fonts from TrueType bytes (Public Sans, bundled with the app).
  factory Form41305.fromFontData({
    required ByteData regular,
    required ByteData bold,
  }) => Form41305(regular: pw.Font.ttf(regular), bold: pw.Font.ttf(bold));

  final pw.Font regular;
  final pw.Font bold;

  /// Lines that fit in the table on the first page.
  static const firstPageRows = 15;

  /// Lines that fit on a continuation sheet.
  static const continuationRows = 36;

  static const _ink = PdfColor.fromInt(0xFF111111);
  static const _rule = PdfColor.fromInt(0xFF222222);
  static const _shade = PdfColor.fromInt(0xFFEDEDED);
  static const _fill = PdfColor.fromInt(0xFF0B3D91);

  static const _certification =
      'I CERTIFY that the information given on this report is complete and '
      'correct to the best of my knowledge and belief.';

  static const _warning =
      'Title 18 U.S.C. Section 1001 makes it a crime for any person knowingly '
      'and willfully to make to any department or agency of the United States '
      'any false, fictitious, or fraudulent statements or representations as '
      'to any matter within its jurisdiction.';

  Future<Uint8List> build(ActualUseReport report) async {
    final doc = pw.Document(
      title:
          'Actual Grazing Use Report - ${report.allotment.title} - '
          'GY ${report.grazingYear}',
      author: report.permit.operatorName,
      creator: 'Allotbook ${report.appVersion}',
      subject: 'BLM Form 4130-5',
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final first = report.lines.take(firstPageRows).toList();
    final rest = report.lines.skip(firstPageRows).toList();
    final continuation = <List<FormLine>>[
      for (var i = 0; i < rest.length; i += continuationRows)
        rest.sublist(
          i,
          i + continuationRows > rest.length
              ? rest.length
              : i + continuationRows,
        ),
    ];
    final totalPages = 1 + continuation.length + 1;
    var page = 1;

    doc.addPage(
      _page(
        report,
        pageNumber: page++,
        totalPages: totalPages,
        child: _firstPage(report, first, continued: continuation.isNotEmpty),
      ),
    );
    for (final (i, lines) in continuation.indexed) {
      doc.addPage(
        _page(
          report,
          pageNumber: page++,
          totalPages: totalPages,
          child: _continuationPage(report, lines, sheet: i + 1),
        ),
      );
    }
    doc.addPage(
      _page(
        report,
        pageNumber: page++,
        totalPages: totalPages,
        child: _attachment(report),
      ),
    );
    return doc.save();
  }

  // ------------------------------------------------------------------ pages

  pw.Page _page(
    ActualUseReport report, {
    required int pageNumber,
    required int totalPages,
    required pw.Widget child,
  }) => pw.Page(
    pageFormat: PdfPageFormat.letter,
    margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 28),
    build: (context) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Expanded(child: child),
        pw.SizedBox(height: 6),
        pw.Row(
          children: [
            pw.Text(
              'Prepared with Allotbook ${report.appVersion} on '
              '${report.prepared.toUs()}',
              style: _small(color: PdfColors.grey700),
            ),
            pw.Spacer(),
            pw.Text(
              'Page $pageNumber of $totalPages',
              style: _small(color: PdfColors.grey700),
            ),
          ],
        ),
      ],
    ),
  );

  pw.Widget _firstPage(
    ActualUseReport report,
    List<FormLine> lines, {
    required bool continued,
  }) {
    final remarks = <String>[
      for (final item in report.lossesAndStrays) item.toString(),
      if (report.remarks.isNotEmpty) report.remarks,
      if (report.headStillOn > 0)
        '${report.headStillOn} head still on the allotment when this report '
            'was prepared.',
      if (continued) 'Additional lines are on the attached continuation sheet.',
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _header(),
        pw.SizedBox(height: 6),
        pw.Text(
          'Return to the Field Office within 15 days after completing your '
          'authorized grazing use (43 CFR 4130.3-2(d)). '
          'PLEASE USE SEPARATE FORM FOR EACH ALLOTMENT USED.',
          textAlign: pw.TextAlign.center,
          style: _small(),
        ),
        pw.SizedBox(height: 8),
        _identity(report),
        pw.SizedBox(height: 8),
        pw.Text(
          'Use a separate line for each date that you either turned livestock '
          'into or took livestock out of an allotment or pasture.',
          style: _small(),
        ),
        pw.SizedBox(height: 4),
        _useTable(lines, rows: firstPageRows),
        pw.SizedBox(height: 8),
        _box(
          'REMARKS (losses, strays, reasons for less than full active use)',
          pw.Text(
            remarks.isEmpty ? ' ' : remarks.join('\n'),
            style: _body(size: 8.5),
            maxLines: 6,
            overflow: pw.TextOverflow.clip,
          ),
          height: 84,
        ),
        pw.SizedBox(height: 8),
        _certificationBlock(),
        pw.Spacer(),
        _blmUseBlock(),
      ],
    );
  }

  pw.Widget _continuationPage(
    ActualUseReport report,
    List<FormLine> lines, {
    required int sheet,
  }) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      _miniHeader(report, 'CONTINUATION SHEET $sheet'),
      pw.SizedBox(height: 10),
      _useTable(lines, rows: continuationRows),
      pw.Spacer(),
      pw.Row(
        children: [
          pw.Expanded(child: _signatureLine('Initials of permittee/lessee')),
          pw.SizedBox(width: 24),
          pw.SizedBox(width: 140, child: _signatureLine('Date')),
        ],
      ),
    ],
  );

  pw.Widget _attachment(ActualUseReport report) {
    final fee = report.feePerAum;
    final estimated = report.estimatedFee;
    final difference = report.totalAums - report.permittedAums;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _miniHeader(report, 'ATTACHMENT: CALCULATION OF AUMs'),
        pw.SizedBox(height: 10),
        pw.Text(
          'Prepared by the permittee/lessee from the dated lines on Form '
          '4130-5. AUMs = number x animal units per head x days x percent '
          'public land / (365/12). Both end dates count; on a move day '
          'livestock are counted in the pasture they move into. Each line is '
          'rounded to the nearest whole AUM.',
          style: _small(),
        ),
        pw.SizedBox(height: 8),
        _periodTable(report),
        pw.SizedBox(height: 14),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(flex: 5, child: _pastureTable(report)),
            pw.SizedBox(width: 14),
            pw.Expanded(
              flex: 4,
              child: _summaryTable([
                ('Actual use', '${_thousands(report.totalAums)} AUMs'),
                (
                  'Permitted (active)',
                  '${_thousands(report.permittedAums)} AUMs',
                ),
                (
                  difference <= 0 ? 'Under permitted' : 'Over permitted',
                  '${_thousands(difference.abs())} AUMs',
                ),
                if (fee != null)
                  ('Fee per AUM, GY ${report.grazingYear}', _money(fee)),
                if (estimated != null) ('Estimated fee', _money(estimated)),
              ]),
            ),
          ],
        ),
        if (report.lossesAndStrays.isNotEmpty) ...[
          pw.SizedBox(height: 14),
          pw.Text('LOSSES AND STRAYS', style: _label()),
          pw.SizedBox(height: 4),
          for (final item in report.lossesAndStrays)
            pw.Bullet(
              text: item.toString(),
              style: _body(size: 9),
              bulletSize: 2.5,
              bulletMargin: const pw.EdgeInsets.only(top: 3.5, right: 6),
            ),
        ],
        if (report.remarks.isNotEmpty) ...[
          pw.SizedBox(height: 12),
          pw.Text('REMARKS', style: _label()),
          pw.SizedBox(height: 4),
          pw.Text(report.remarks, style: _body(size: 9)),
        ],
        pw.Spacer(),
        pw.Text(
          'Estimated fee is for the permittee\'s reference only. BLM issues '
          'the grazing bill.',
          style: _small(color: PdfColors.grey700),
        ),
      ],
    );
  }

  // --------------------------------------------------------------- blocks

  pw.Widget _header() => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Form 4130-5', style: _body(size: 8, bold: true)),
          pw.Spacer(),
          pw.Text('OMB Control No. 1004-0041', style: _body(size: 8)),
        ],
      ),
      pw.SizedBox(height: 2),
      pw.Center(
        child: pw.Column(
          children: [
            pw.Text('UNITED STATES', style: _body(size: 9, bold: true)),
            pw.Text(
              'DEPARTMENT OF THE INTERIOR',
              style: _body(size: 9, bold: true),
            ),
            pw.Text(
              'BUREAU OF LAND MANAGEMENT',
              style: _body(size: 9, bold: true),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'ACTUAL GRAZING USE REPORT',
              style: _body(size: 13, bold: true).copyWith(letterSpacing: 0.6),
            ),
          ],
        ),
      ),
    ],
  );

  pw.Widget _miniHeader(ActualUseReport report, String title) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        children: [
          pw.Text('Form 4130-5', style: _body(size: 8, bold: true)),
          pw.Spacer(),
          pw.Text('ACTUAL GRAZING USE REPORT', style: _body(size: 8)),
        ],
      ),
      pw.SizedBox(height: 6),
      pw.Text(title, style: _body(size: 12, bold: true)),
      pw.SizedBox(height: 6),
      pw.Table(
        border: pw.TableBorder.all(color: _rule, width: 0.6),
        children: [
          pw.TableRow(
            children: [
              _cellField('Operator', report.permit.operatorName),
              _cellField(
                'Authorization number',
                report.permit.authorizationNumber,
              ),
              _cellField('Allotment (name and number)', report.allotment.title),
              _cellField('Grazing year', '${report.grazingYear}'),
            ],
          ),
        ],
      ),
    ],
  );

  pw.Widget _identity(ActualUseReport report) {
    final permit = report.permit;
    final address = permit.address.trim();
    return pw.Table(
      border: pw.TableBorder.all(color: _rule, width: 0.6),
      columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(2)},
      children: [
        pw.TableRow(
          children: [
            _cellField(
              '1. Operator name and address',
              address.isEmpty
                  ? permit.operatorName
                  : '${permit.operatorName}\n$address',
              minHeight: 44,
            ),
            _cellField(
              '2. Authorization number',
              permit.authorizationNumber,
              minHeight: 44,
            ),
          ],
        ),
        pw.TableRow(
          children: [
            _cellField(
              '3. Allotment (name and number)',
              report.allotment.number.isEmpty
                  ? report.allotment.name
                  : '${report.allotment.name}   ${report.allotment.number}',
            ),
            _cellField(
              '4. Grazing year / Field office',
              permit.fieldOffice.isEmpty
                  ? '${report.grazingYear}'
                  : '${report.grazingYear}   ${permit.fieldOffice}',
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _useTable(List<FormLine> lines, {required int rows}) {
    const widths = {
      0: pw.FlexColumnWidth(2.3),
      1: pw.FlexColumnWidth(1.25),
      2: pw.FlexColumnWidth(2.1),
      3: pw.FlexColumnWidth(2.1),
      4: pw.FlexColumnWidth(2.0),
    };
    final header = pw.Table(
      border: const pw.TableBorder(
        left: pw.BorderSide(color: _rule, width: 0.6),
        right: pw.BorderSide(color: _rule, width: 0.6),
        top: pw.BorderSide(color: _rule, width: 0.6),
        verticalInside: pw.BorderSide(color: _rule, width: 0.6),
      ),
      columnWidths: const {
        0: pw.FlexColumnWidth(2.3),
        1: pw.FlexColumnWidth(1.25),
        2: pw.FlexColumnWidth(4.2),
        3: pw.FlexColumnWidth(2.0),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _shade),
          children: [
            _headCell(''),
            _headCell(''),
            _headCell('NUMBER AND KIND OR CLASS OF LIVESTOCK'),
            _headCell(''),
          ],
        ),
      ],
    );
    final table = pw.Table(
      border: pw.TableBorder.all(color: _rule, width: 0.6),
      columnWidths: widths,
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _shade),
          children: [
            _headCell('PASTURE'),
            _headCell('DATE\n(mm/dd/yyyy)'),
            _headCell('TURNED IN'),
            _headCell('TAKEN OUT'),
            _headCell('NOTE'),
          ],
        ),
        for (var i = 0; i < rows; i++)
          i < lines.length ? _lineRow(lines[i]) : _blankRow(),
      ],
    );
    return pw.Column(children: [header, table]);
  }

  pw.TableRow _lineRow(FormLine line) => pw.TableRow(
    children: [
      _dataCell(line.pasture),
      _dataCell(line.date.toUs(), align: pw.TextAlign.center),
      _dataCell(line.turnedIn),
      _dataCell(line.takenOut),
      _dataCell(line.remark, size: 7.5, color: PdfColors.grey800),
    ],
  );

  pw.TableRow _blankRow() =>
      pw.TableRow(children: [for (var i = 0; i < 5; i++) _dataCell('')]);

  pw.Widget _certificationBlock() => pw.Container(
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _rule, width: 0.6),
    ),
    padding: const pw.EdgeInsets.fromLTRB(8, 6, 8, 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text('CERTIFICATION', style: _label()),
        pw.SizedBox(height: 3),
        pw.Text(_certification, style: _body(size: 8.5)),
        pw.SizedBox(height: 22),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(child: _signatureLine('Signature of permittee/lessee')),
            pw.SizedBox(width: 24),
            pw.SizedBox(width: 140, child: _signatureLine('Date')),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Text(_warning, style: _small()),
      ],
    ),
  );

  pw.Widget _blmUseBlock() => pw.Container(
    height: 46,
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _rule, width: 0.6),
      color: const PdfColor.fromInt(0xFFF7F7F7),
    ),
    padding: const pw.EdgeInsets.all(6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: pw.Text('FOR BLM USE ONLY', style: _label())),
        pw.SizedBox(width: 110, child: _smallField('Date received')),
        pw.SizedBox(width: 110, child: _smallField('Entered by')),
      ],
    ),
  );

  pw.Widget _periodTable(ActualUseReport report) {
    final rows = report.periods;
    return pw.Table(
      border: pw.TableBorder.all(color: _rule, width: 0.6),
      columnWidths: const {
        0: pw.FlexColumnWidth(2.6),
        1: pw.FlexColumnWidth(1),
        2: pw.FlexColumnWidth(1.3),
        3: pw.FlexColumnWidth(1.5),
        4: pw.FlexColumnWidth(1.5),
        5: pw.FlexColumnWidth(0.9),
        6: pw.FlexColumnWidth(0.9),
        7: pw.FlexColumnWidth(1.1),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _shade),
          children: [
            _headCell('PASTURE'),
            _headCell('NUMBER'),
            _headCell('KIND'),
            _headCell('BEGIN'),
            _headCell('END'),
            _headCell('DAYS'),
            _headCell('% PL'),
            _headCell('AUMs'),
          ],
        ),
        for (final line in rows)
          pw.TableRow(
            children: [
              _dataCell(line.pasture),
              _dataCell('${line.period.head}', align: pw.TextAlign.right),
              _dataCell(line.period.kind.label),
              _dataCell(line.period.begin.toUs(), align: pw.TextAlign.center),
              _dataCell(line.period.end.toUs(), align: pw.TextAlign.center),
              _dataCell('${line.period.days}', align: pw.TextAlign.right),
              _dataCell(
                _percent(line.period.percentPublicLand),
                align: pw.TextAlign.right,
              ),
              _dataCell(
                _thousands(line.period.aums),
                align: pw.TextAlign.right,
              ),
            ],
          ),
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _shade),
          children: [
            _dataCell('Total', bold: true),
            for (var i = 0; i < 6; i++) _dataCell(''),
            _dataCell(
              _thousands(report.totalAums),
              bold: true,
              align: pw.TextAlign.right,
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _pastureTable(ActualUseReport report) => pw.Table(
    border: pw.TableBorder.all(color: _rule, width: 0.6),
    columnWidths: const {
      0: pw.FlexColumnWidth(2.4),
      1: pw.FlexColumnWidth(1.4),
      2: pw.FlexColumnWidth(1),
    },
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _shade),
        children: [
          _headCell('PASTURE'),
          _headCell('HEAD-DAYS'),
          _headCell('AUMs'),
        ],
      ),
      for (final entry in report.aumsByPasture.entries)
        pw.TableRow(
          children: [
            _dataCell(entry.key),
            _dataCell(
              _thousands(report.headDaysByPasture[entry.key] ?? 0),
              align: pw.TextAlign.right,
            ),
            _dataCell(_thousands(entry.value), align: pw.TextAlign.right),
          ],
        ),
    ],
  );

  pw.Widget _summaryTable(List<(String, String)> rows) => pw.Table(
    border: pw.TableBorder.all(color: _rule, width: 0.6),
    columnWidths: const {0: pw.FlexColumnWidth(1.6), 1: pw.FlexColumnWidth(1)},
    children: [
      for (final (i, row) in rows.indexed)
        pw.TableRow(
          decoration: i == 0 ? const pw.BoxDecoration(color: _shade) : null,
          children: [
            _dataCell(row.$1, bold: i == 0),
            _dataCell(row.$2, bold: i == 0, align: pw.TextAlign.right),
          ],
        ),
    ],
  );

  // ---------------------------------------------------------------- cells

  pw.Widget _box(String title, pw.Widget child, {double? height}) =>
      pw.Container(
        height: height,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _rule, width: 0.6),
        ),
        padding: const pw.EdgeInsets.fromLTRB(8, 5, 8, 5),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(title, style: _label()),
            pw.SizedBox(height: 3),
            pw.Expanded(child: child),
          ],
        ),
      );

  pw.Widget _cellField(String label, String value, {double minHeight = 30}) =>
      pw.Container(
        constraints: pw.BoxConstraints(minHeight: minHeight),
        padding: const pw.EdgeInsets.fromLTRB(5, 3, 5, 4),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: _small()),
            pw.SizedBox(height: 2),
            pw.Text(value, style: _filled(size: 10)),
          ],
        ),
      );

  pw.Widget _headCell(String text) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3),
    alignment: pw.Alignment.center,
    child: pw.Text(
      text,
      textAlign: pw.TextAlign.center,
      style: _body(size: 7, bold: true),
    ),
  );

  pw.Widget _dataCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    double size = 8.5,
    bool bold = false,
    PdfColor? color,
  }) => pw.Container(
    height: 16,
    padding: const pw.EdgeInsets.symmetric(horizontal: 4),
    alignment: switch (align) {
      pw.TextAlign.right => pw.Alignment.centerRight,
      pw.TextAlign.center => pw.Alignment.center,
      _ => pw.Alignment.centerLeft,
    },
    child: pw.Text(
      text,
      maxLines: 1,
      overflow: pw.TextOverflow.clip,
      textAlign: align,
      style: bold
          ? _body(size: size, bold: true)
          : _filled(size: size, color: color),
    ),
  );

  pw.Widget _signatureLine(String label) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Container(height: 0.6, color: _rule),
      pw.SizedBox(height: 2),
      pw.Text(label, style: _small()),
    ],
  );

  pw.Widget _smallField(String label) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(label, style: _small()),
      pw.SizedBox(height: 16),
      pw.Container(height: 0.5, color: _rule),
    ],
  );

  // --------------------------------------------------------------- styles

  pw.TextStyle _body({double size = 9, bool bold = false, PdfColor? color}) =>
      pw.TextStyle(
        font: bold ? this.bold : regular,
        fontSize: size,
        color: color ?? _ink,
      );

  /// Entries the permittee filled in, set apart from the form's own text.
  pw.TextStyle _filled({double size = 9, PdfColor? color}) =>
      pw.TextStyle(font: regular, fontSize: size, color: color ?? _fill);

  pw.TextStyle _label() => _body(size: 7.5, bold: true);

  pw.TextStyle _small({PdfColor? color}) => _body(size: 6.8, color: color);

  static String _money(double value) {
    final cents = (value * 100).round();
    return '\$${_thousands(cents ~/ 100)}.'
        '${(cents % 100).toString().padLeft(2, '0')}';
  }

  /// 7236 -> "7,236".
  static String _thousands(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static String _percent(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
}
