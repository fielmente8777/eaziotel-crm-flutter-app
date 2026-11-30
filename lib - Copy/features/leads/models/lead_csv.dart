// ============================================================
// LEAD CSV (web: utils/csv.js + Leads/leadUtils.js)
//
//   parse     : CSV text with a header row -> one map per row
//   rowToLead : one row -> the lead POST /api/v1/leads/import expects
//   encode    : leads -> CSV text for Excel (internal fields left out)
// ============================================================

import 'dart:convert';

class LeadCsv {
  LeadCsv._();

  /// Internal fields that mean nothing in an exported sheet
  static const _hiddenFields = {
    '_id',
    'ndid',
    'hId',
    'updatedAt',
    'updated_at',
  };

  /// Column names (lower case, letters only) accepted for each lead field
  static const _importColumns = {
    'Name': ['name', 'fullname', 'customername', 'clientname'],
    'Email': ['email', 'emailaddress', 'mail'],
    'Contact': [
      'phone',
      'contact',
      'mobilenumber',
      'phonenumber',
      'whatsappnumber',
    ],
    'status': ['status', 'leadstatus', 'stage'],
    'Message': ['message', 'leadmessage', 'notes'],
    'created_from': ['createdfrom', 'source', 'createdsource', 'leadsource'],
    'Created_at': [
      'date',
      'createdat',
      'createdon',
      'timestamp',
      'added',
      'datecreated',
    ],
  };

  // ============================================================
  // READ
  // ============================================================

  static List<Map<String, String>> parse(String text) {
    final source = text.startsWith('﻿') ? text.substring(1) : text;
    final rows = _rows(source, _delimiter(source));
    if (rows.isEmpty) return const [];

    final headers = rows.first.map((h) => h.trim()).toList();

    return [
      for (final cells in rows.skip(1))
        // a line with nothing in it is not a lead
        if (cells.any((c) => c.trim().isNotEmpty))
          {
            for (var i = 0; i < headers.length; i++)
              if (headers[i].isNotEmpty)
                headers[i]: i < cells.length ? cells[i] : '',
          },
    ];
  }

  /// Comma, or ; / tab when the header line uses those (Excel in some regions)
  static String _delimiter(String text) {
    final end = text.indexOf('\n');
    final header = end < 0 ? text : text.substring(0, end);
    var best = ',';
    var most = ','.allMatches(header).length;
    for (final d in const [';', '\t']) {
      final count = d.allMatches(header).length;
      if (count > most) {
        best = d;
        most = count;
      }
    }
    return best;
  }

  static List<List<String>> _rows(String text, String delimiter) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;

    void endCell() {
      row.add(cell.toString());
      cell.clear();
    }

    void endRow() {
      endCell();
      rows.add(row);
      row = <String>[];
    }

    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (quoted) {
        if (c != '"') {
          cell.write(c);
        } else if (i + 1 < text.length && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else if (c == '"' && cell.isEmpty) {
        quoted = true;
      } else if (c == delimiter) {
        endCell();
      } else if (c == '\n') {
        endRow();
      } else if (c != '\r') {
        cell.write(c);
      }
    }
    if (cell.isNotEmpty || row.isNotEmpty) endRow();

    return rows;
  }

  /// The whole row is also kept under other_details, so no column is lost
  static Map<String, dynamic> rowToLead(Map<String, String> row) {
    final byColumn = {
      for (final e in row.entries)
        e.key.toLowerCase().replaceAll(RegExp('[^a-z]'), ''): e.value,
    };

    String pick(String field) {
      for (final column in _importColumns[field]!) {
        final value = byColumn[column];
        if (value != null && value.isNotEmpty) return value;
      }
      return '';
    }

    return {
      'Name': pick('Name'),
      'Email': pick('Email'),
      'Contact': pick('Contact'),
      'status': pick('status'),
      'Message': pick('Message'),
      'created_from': pick('created_from').toLowerCase(),
      'Created_at': _importDate(pick('Created_at')),
      'other_details': row,
    };
  }

  /// "2023-02-27 - 19:16" -> ISO time, null in any other format (same as web;
  /// the server then uses the import time)
  static String? _importDate(String text) {
    final parts = text.split(' - ');
    if (parts.length < 2) return null;
    final date = parts[0].split('-').map(int.tryParse).toList();
    final time = parts[1].split(':').map(int.tryParse).toList();
    if (date.length != 3 || time.length < 2) return null;
    if (date.contains(null) || time.take(2).contains(null)) return null;

    return DateTime.utc(
      date[0]!,
      date[1]!,
      date[2]!,
      time[0]!,
      time[1]!,
    ).toIso8601String();
  }

  // ============================================================
  // WRITE
  // ============================================================

  /// Columns = every field seen, in the order they first appear.
  /// Nested values are written as JSON.
  static String encode(List<Map<String, dynamic>> leads) {
    final columns = <String>{
      for (final lead in leads)
        ...lead.keys.where((k) => !_hiddenFields.contains(k)),
    }.toList();

    final lines = [
      columns.map(_cell).join(','),
      for (final lead in leads)
        columns.map((c) => _cell(_text(lead[c]))).join(','),
    ];

    // the byte order mark makes Excel read the file as UTF-8
    return '﻿${lines.join('\r\n')}';
  }

  static String _text(dynamic value) {
    if (value == null) return '';
    if (value is Map || value is List) return jsonEncode(value);
    return value.toString();
  }

  static String _cell(String text) {
    if (!text.contains(RegExp('[",\r\n]'))) return text;
    return '"${text.replaceAll('"', '""')}"';
  }
}
