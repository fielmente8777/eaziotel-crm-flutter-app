// ============================================================
// WHATSAPP CONTACT IMPORT  (contacts from an Excel / CSV file)
//
// Same as the web dashboard (utils/importWhatsAppContacts.js):
//   1. find the phone column (phone / mobile / whatsapp / contact ...)
//   2. take the matching name column if there is one
//   3. put a country code in front of every number with a leading "+" (E.164),
//      +91 for a 10-digit Indian mobile, same as the web import
//   4. keep each number once; list the rows we could not read
//
// .xlsx = XML inside a zip, opened with `archive` (same as email_import.dart,
// a separate Excel package clashed with the app's `archive`/`image` versions).
// .xls (old Excel) does not work -> save it as .xlsx or .csv.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

/// One contact read from the file
class WaImportContact {
  const WaImportContact({required this.name, required this.phone});

  final String name;
  final String phone;

  Map<String, String> toJson() => {'name': name, 'phone': phone};
}

/// A row we could not read (bad / missing number)
class WaInvalidRow {
  const WaInvalidRow({
    required this.sheet,
    required this.row,
    required this.phone,
    required this.reason,
  });

  final String sheet;
  final int row;
  final String phone;
  final String reason;
}

/// Result of reading a file
class WaImportResult {
  const WaImportResult({
    required this.contacts,
    required this.totalRows,
    required this.invalidRows,
  });

  final List<WaImportContact> contacts;
  final int totalRows;
  final List<WaInvalidRow> invalidRows;

  int get valid => contacts.length;
  int get invalid => invalidRows.length;
  int get duplicates => totalRows - invalid - valid;
}

class WhatsappContactImport {
  WhatsappContactImport._();

  static const Set<String> _phoneHeaders = {
    'phone',
    'phonenumber',
    'mobile',
    'mobilenumber',
    'contact',
    'contactno',
    'contactnumber',
    'whatsapp',
    'whatsappnumber',
    'number',
    'mobileno',
  };

  static const Set<String> _nameHeaders = {
    'name',
    'fullname',
    'contactname',
    'customername',
    'guestname',
  };

  /// "98765-43210" / "91 98765 43210" -> "+919876543210"
  /// (country code in front, with "+", same as the web); '' = not valid
  static String normalizePhone(Object? value) {
    if (value == null) return '';

    var phone = value.toString().trim();
    if (phone.isEmpty) return '';

    // Excel / Google Sheets store a long number in scientific form, e.g.
    // 8820445101 -> "8.820445101E9". Expand it back to the full number first,
    // otherwise stripping the "." and "E" leaves the exponent digit ("9") stuck
    // to the number (88204451019).
    if (RegExp(r'^[+-]?\d*\.?\d+[eE][+-]?\d+$').hasMatch(phone) ||
        RegExp(r'^\d+\.0+$').hasMatch(phone)) {
      final d = double.tryParse(phone);
      if (d != null && d.isFinite && d == d.roundToDouble()) {
        phone = d.toInt().toString();
      }
    }

    // keep only digits and a leading +
    phone = phone.replaceAll(RegExp(r'[^\d+]'), '');

    // 00 international prefix -> +
    if (phone.startsWith('00')) phone = '+${phone.substring(2)}';

    final hadPlus = phone.startsWith('+');
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';

    // Always put a country code in front, with a leading "+" (E.164), same as
    // the web import: "+918820445101". A 10-digit mobile (also with the trunk 0,
    // 09876543210) is Indian -> +91; a number already written with a country
    // code (had a + / 11-15 digits) keeps its digits.
    if (RegExp(r'^0?[6-9]\d{9}$').hasMatch(digits)) {
      phone = '+91${digits.substring(digits.length - 10)}';
    } else if (hadPlus || RegExp(r'^\d{11,15}$').hasMatch(digits)) {
      phone = '+$digits';
    } else {
      return '';
    }

    return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone) ? phone : '';
  }

  /// Read the file. Throws [FormatException] when nothing can be used.
  static Future<WaImportResult> fromFile(String path) async {
    final lower = path.toLowerCase();

    if (lower.endsWith('.xls')) {
      throw const FormatException(
        'Old .xls files are not supported. Please save it as .xlsx or .csv.',
      );
    }
    if (!lower.endsWith('.xlsx') && !lower.endsWith('.csv')) {
      throw const FormatException('Only CSV and XLSX files are supported.');
    }

    final bytes = await File(path).readAsBytes();

    final sheets = lower.endsWith('.xlsx')
        ? _xlsxSheets(bytes)
        : {'CSV': _csvRows(utf8.decode(bytes, allowMalformed: true))};

    final contacts = <String, WaImportContact>{};
    final invalid = <WaInvalidRow>[];
    var totalRows = 0;

    sheets.forEach((sheetName, rows) {
      if (rows.length < 2) return;

      final headers = rows.first.map(_header).toList();
      final phoneIndex = headers.indexWhere(_phoneHeaders.contains);
      if (phoneIndex == -1) return; // no phone column in this sheet

      final nameIndex = headers.indexWhere(_nameHeaders.contains);

      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        final rawPhone = phoneIndex < row.length ? row[phoneIndex] : '';
        if (rawPhone.trim().isEmpty) continue;

        totalRows++;

        final phone = normalizePhone(rawPhone);
        if (phone.isEmpty) {
          invalid.add(
            WaInvalidRow(
              sheet: sheetName,
              row: i + 1,
              phone: rawPhone,
              reason: 'Invalid phone number',
            ),
          );
          continue;
        }

        contacts.putIfAbsent(
          phone,
          () => WaImportContact(
            name: (nameIndex >= 0 && nameIndex < row.length)
                ? row[nameIndex].trim()
                : '',
            phone: phone,
          ),
        );
      }
    });

    if (contacts.isEmpty) {
      throw const FormatException(
        'No valid phone numbers found. Check the column headers '
        '(phone / mobile / whatsapp) and the number format.',
      );
    }

    return WaImportResult(
      contacts: contacts.values.toList(),
      totalRows: totalRows,
      invalidRows: invalid,
    );
  }

  /// Every sheet of a .xlsx / .csv file as raw rows (sheet name -> rows), for
  /// other importers (Trade Directory). Throws [FormatException] for other types.
  static Future<Map<String, List<List<String>>>> readSheets(String path) async {
    final lower = path.toLowerCase();
    if (lower.endsWith('.xls')) {
      throw const FormatException(
        'Old .xls files are not supported. Please save it as .xlsx or .csv.',
      );
    }
    if (!lower.endsWith('.xlsx') && !lower.endsWith('.csv')) {
      throw const FormatException('Only CSV and XLSX files are supported.');
    }
    final bytes = await File(path).readAsBytes();
    return lower.endsWith('.xlsx')
        ? _xlsxSheets(bytes)
        : {'CSV': _csvRows(utf8.decode(bytes, allowMalformed: true))};
  }

  /// lowercase, no spaces / underscores / punctuation
  static String _header(String value) =>
      value.toLowerCase().trim().replaceAll(RegExp(r'[^a-z0-9]'), '');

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
  // XLSX  (sheet name -> rows)
  // ============================================================

  static Map<String, List<List<String>>> _xlsxSheets(List<int> bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);

    String read(String name) {
      final file = archive.files.where((f) => f.isFile && f.name == name);
      return file.isEmpty
          ? ''
          : utf8.decode(file.first.content, allowMalformed: true);
    }

    // Excel keeps all text in one place (sharedStrings); cells hold its index
    final shared = <String>[
      for (final si in RegExp(
        r'<si>(.*?)</si>',
        dotAll: true,
      ).allMatches(read('xl/sharedStrings.xml')))
        _xmlText(si[1]!),
    ];

    final result = <String, List<List<String>>>{};
    var index = 0;
    for (final f in archive.files) {
      if (f.isFile &&
          f.name.startsWith('xl/worksheets/') &&
          f.name.endsWith('.xml')) {
        index++;
        result['Sheet $index'] = _sheetRows(read(f.name), shared);
      }
    }
    return result;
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
          final idx = int.tryParse(
            RegExp(r'<v>(.*?)</v>').firstMatch(inner)?[1] ?? '',
          );
          value = idx != null && idx < shared.length ? shared[idx] : '';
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
