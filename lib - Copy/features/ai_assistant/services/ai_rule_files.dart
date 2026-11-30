// ============================================================
// AI RULES <-> CSV / JSON FILE  (web: pages/AiTraining/ruleFiles.js)
// Columns / keys: ruleText, category, enabled. Back up the rules, edit them
// in a spreadsheet, or copy them to another property.
// ============================================================

import 'dart:convert';

import 'package:eazotel/features/leads/models/lead_csv.dart';

import '../models/ai_training_models.dart';

/// One rule read from a file
typedef RuleRow = ({String ruleText, String category, bool enabled});

class AiRuleFiles {
  AiRuleFiles._();

  static const int maxImport = 500;

  static const _yes = ['true', '1', 'yes', 'on', 'active'];
  static const _no = ['false', '0', 'no', 'off', 'inactive'];

  // ============================================================
  // EXPORT
  // ============================================================

  static String toJson(List<AiRule> rules) =>
      const JsonEncoder.withIndent('  ').convert([
        for (final r in rules)
          {
            'ruleText': r.ruleText,
            'category': r.category,
            'enabled': r.enabled,
          },
      ]);

  /// With a BOM so Excel reads Hindi / ₹ correctly
  static String toCsv(List<AiRule> rules) {
    String cell(String v) =>
        RegExp(r'[",\n\r]').hasMatch(v) ? '"${v.replaceAll('"', '""')}"' : v;

    final lines = [
      'ruleText,category,enabled',
      for (final r in rules)
        '${cell(r.ruleText)},${cell(r.category)},${r.enabled}',
    ];
    return '﻿${lines.join('\r\n')}';
  }

  // ============================================================
  // IMPORT  (throws FormatException with a message to show)
  // ============================================================

  static List<RuleRow> read(String fileName, String text) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    if (ext != 'csv' && ext != 'json') {
      throw const FormatException('Pick a .csv or .json file.');
    }

    final source = text.startsWith('﻿') ? text.substring(1) : text;
    final List<Map<String, dynamic>> rows;

    if (ext == 'json') {
      dynamic data;
      try {
        data = jsonDecode(source);
      } catch (_) {
        throw const FormatException("That JSON file can't be read.");
      }
      if (data is! List) {
        throw const FormatException('The JSON file must hold a list of rules.');
      }
      rows = [
        for (final e in data) e is Map ? Map<String, dynamic>.from(e) : {},
      ];
    } else {
      rows = LeadCsv.parse(source).map((r) => <String, dynamic>{...r}).toList();
    }

    if (rows.isEmpty) throw const FormatException('The file has no rules.');
    if (rows.length > maxImport) {
      throw const FormatException('Import up to $maxImport rules at a time.');
    }

    return [for (var i = 0; i < rows.length; i++) _toRule(rows[i], i)];
  }

  static RuleRow _toRule(Map<String, dynamic> row, int index) {
    final line = 'Row ${index + 1}';
    final ruleText = '${row['ruleText'] ?? ''}'.trim();
    if (ruleText.isEmpty) throw FormatException('$line: ruleText is empty.');

    final rawCategory = '${row['category'] ?? ''}'.trim().toLowerCase();
    final category = rawCategory.isEmpty
        ? AiRuleCategory.defaultValue
        : rawCategory;
    if (!AiRuleCategory.isKnown(category)) {
      throw FormatException('$line: unknown category "$category".');
    }

    var enabled = true;
    final raw = row['enabled'];
    if (raw is bool) {
      enabled = raw;
    } else if (raw != null && '$raw'.trim().isNotEmpty) {
      final value = '$raw'.trim().toLowerCase();
      if (_no.contains(value)) {
        enabled = false;
      } else if (!_yes.contains(value)) {
        throw FormatException('$line: enabled must be true or false.');
      }
    }

    return (ruleText: ruleText, category: category, enabled: enabled);
  }
}
