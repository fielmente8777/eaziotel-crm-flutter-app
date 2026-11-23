// ============================================================
// EMAIL IMPORT  (get emails from an Excel / CSV file)
//
// Same as the web dashboard:
//   1. if the first row has a column like "email" -> only that column
//   2. otherwise any valid email found anywhere in the sheet
// Duplicate emails only once, all in lowercase.
//
// .xlsx = XML inside a zip. We open it with `archive` (a separate Excel
// package clashed with the app's `image` package).
// .xls (old Excel) does not work -> save it as .xlsx or .csv.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

import '../models/email_address.dart';

class EmailImport {
  EmailImport._();

  static const Set<String> _emailHeaders = {
    'email',
    'emailaddress',
    'emailid',
    'emailids',
    'mail',
    'mailid',
    'mailaddress',
    'recipient',
    'recipientemail',
    'recipientemailaddress',
    'e-mail',
    'e-mailaddress',
  };

  /// Every address in the file, cleaned like the web (accents removed,
  /// lower case, duplicates once). `invalid` = what could not be fixed.
  static Future<({List<String> valid, List<String> invalid})> fromFile(
    String path,
  ) async {
    final lower = path.toLowerCase();
    final bytes = await File(path).readAsBytes();

    if (lower.endsWith('.xls')) {
      throw const FormatException(
        'Old .xls files are not supported. Please save it as .xlsx or .csv.',
      );
    }

    final sheets = lower.endsWith('.xlsx')
        ? _xlsxSheets(bytes)
        : [_csvRows(_decodeText(bytes))];

    final raw = <String>[];
    for (final sheet in sheets) {
      raw.addAll(_cellsFromRows(sheet));
    }
    return cleanEmails(raw);
  }

  /// UTF-8 first; Excel "CSV (Comma delimited)" is Windows-1252 (≈ Latin-1)
  static String _decodeText(List<int> bytes) {
    try {
      final text = utf8.decode(bytes);
      return text.isNotEmpty && text.codeUnitAt(0) == 0xFEFF
          ? text.substring(1)
          : text;
    } on FormatException {
      return latin1.decode(bytes);
    }
  }

  // ============================================================
  // ROWS -> ADDRESS CELLS
  // ============================================================

  static Iterable<String> _cellsFromRows(List<List<String>> rows) sync* {
    if (rows.isEmpty) return;

    String header(String v) =>
        v.trim().toLowerCase().replaceAll(RegExp(r'[s_]+'), '');

    final emailColumns = [
      for (var i = 0; i < rows.first.length; i++)
        if (_emailHeaders.contains(header(rows.first[i]))) i,
    ];

    // an "email" column: every filled cell in it (bad ones are counted)
    if (emailColumns.isNotEmpty) {
      for (final row in rows.skip(1)) {
        for (final i in emailColumns) {
          if (i < row.length && row[i].trim().isNotEmpty) yield row[i];
        }
      }
      return;
    }

    // no header: any cell that looks like an address
    for (final row in rows) {
      for (final cell in row) {
        if (cell.contains('@')) yield cell;
      }
    }
  }

  // ============================================================
  // CSV  (commas inside quotes work too)
  // ============================================================

  static List<List<String>> _csvRows(String text) {
    final rows = <List<String>>[];
    final row = <String>[];
    final cell = StringBuffer();
    var quoted = false;

    void endCell() {
      row.add(cell.toString());
      cell.clear();
    }

    void endRow() {
      endCell();
      if (row.any((c) => c.trim().isNotEmpty)) rows.add(List.of(row));
      row.clear();
    }

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];

      if (quoted) {
        if (ch == '"' && i + 1 < text.length && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else if (ch == '"') {
          quoted = false;
        } else {
          cell.write(ch);
        }
      } else if (ch == '"') {
        quoted = true;
      } else if (ch == ',' || ch == ';' || ch == '\t') {
        endCell();
      } else if (ch == '\n') {
        endRow();
      } else if (ch != '\r') {
        cell.write(ch);
      }
    }
    endRow();

    return rows;
  }

  // ============================================================
  // XLSX  (rows of each sheet)
  // ============================================================

  static List<List<List<String>>> _xlsxSheets(List<int> bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);

    String read(String name) {
      final file = archive.files.where((f) => f.isFile && f.name == name);
      return file.isEmpty
          ? ''
          : utf8.decode(file.first.content, allowMalformed: true);
    }

    // Excel keeps all text in one place (sharedStrings); cells hold only a number
    final shared = <String>[
      for (final si in RegExp(
        r'<si>(.*?)</si>',
        dotAll: true,
      ).allMatches(read('xl/sharedStrings.xml')))
        _xmlText(si[1]!),
    ];

    final sheets = archive.files
        .where(
          (f) =>
              f.isFile &&
              f.name.startsWith('xl/worksheets/') &&
              f.name.endsWith('.xml'),
        )
        .map((f) => f.name)
        .toList();

    return [for (final name in sheets) _sheetRows(read(name), shared)];
  }

  static List<List<String>> _sheetRows(String xml, List<String> shared) {
    final rows = <List<String>>[];

    for (final rowMatch in RegExp(
      r'<row[^>]*>(.*?)</row>',
      dotAll: true,
    ).allMatches(xml)) {
      final cells = <int, String>{};

      for (final c in RegExp(
        r'<c([^>]*?)(?:/>|>(.*?)</c>)',
        dotAll: true,
      ).allMatches(rowMatch[1]!)) {
        final attrs = c[1] ?? '';
        final inner = c[2] ?? '';
        final ref = RegExp(r'r="([A-Z]+)\d+"').firstMatch(attrs)?[1] ?? '';
        final type = RegExp(r't="(\w+)"').firstMatch(attrs)?[1] ?? '';

        String value;
        if (type == 's') {
          final index = int.tryParse(
            RegExp(r'<v>(.*?)</v>').firstMatch(inner)?[1] ?? '',
          );
          value = index != null && index < shared.length ? shared[index] : '';
        } else if (type == 'inlineStr') {
          value = _xmlText(inner);
        } else {
          value = _unescape(
            RegExp(r'<v>(.*?)</v>').firstMatch(inner)?[1] ?? '',
          );
        }

        cells[ref.isEmpty ? cells.length : _column(ref)] = value;
      }

      if (cells.isEmpty) continue;
      final width = cells.keys.reduce((a, b) => a > b ? a : b) + 1;
      rows.add([for (var i = 0; i < width; i++) cells[i] ?? '']);
    }

    return rows;
  }

  /// "A" -> 0, "B" -> 1, "AA" -> 26
  static int _column(String letters) =>
      letters.codeUnits.fold(0, (sum, c) => sum * 26 + (c - 64)) - 1;

  /// All the text inside `<t>...</t>`
  static String _xmlText(String xml) => _unescape(
    RegExp(
      r'<t[^>]*>(.*?)</t>',
      dotAll: true,
    ).allMatches(xml).map((m) => m[1]!).join(),
  );

  static String _unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}
