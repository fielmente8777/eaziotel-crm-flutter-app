// ============================================================
// AI TRAINING MODELS  (web: pages/AiTraining)
//   AiRule        : one rule the AI follows (chat or voice)
//   FlaggedReply  : an AI reply corrected in a real chat, waiting for review
//   VoiceSettings : on / off switches of the phone assistant
// Field names from gian services/aiInstruction.service.ts + aiFeedback.service.ts
// ============================================================

import 'package:flutter/material.dart';

String _str(dynamic v) => v == null ? '' : v.toString();

DateTime? _date(dynamic v) {
  if (v == null) return null;
  if (v is Map && v[r'$date'] != null) {
    return DateTime.tryParse('${v[r'$date']}');
  }
  return DateTime.tryParse(v.toString());
}

// ============================================================
// CATEGORY (same list as web constants.js)
// ============================================================

class AiRuleCategory {
  const AiRuleCategory(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  static const String defaultValue = 'other';

  static const List<AiRuleCategory> all = [
    AiRuleCategory('tone', 'Tone', Color(0xFF0EA5E9)),
    AiRuleCategory('policy', 'Policy', Color(0xFFF59E0B)),
    AiRuleCategory('discounts', 'Discounts', Color(0xFF16A34A)),
    AiRuleCategory('restricted_topic', 'Restricted Topic', Color(0xFFEF4444)),
    AiRuleCategory('escalation', 'Escalation', Color(0xFF8B5CF6)),
    AiRuleCategory('other', 'Other', Color(0xFF64748B)),
  ];

  /// Unknown value -> Other
  static AiRuleCategory of(String? value) =>
      all.firstWhere((c) => c.value == value, orElse: () => all.last);

  static bool isKnown(String value) => all.any((c) => c.value == value);
}

// ============================================================
// RULE
// ============================================================

class AiRule {
  const AiRule({
    required this.id,
    required this.ruleText,
    required this.category,
    required this.enabled,
    this.createdAt,
  });

  final String id;
  final String ruleText;
  final String category;
  final bool enabled;
  final DateTime? createdAt;

  factory AiRule.fromJson(Map<String, dynamic> json) => AiRule(
    id: _str(json['_id'] ?? json['id']),
    ruleText: _str(json['ruleText']).trim(),
    category: _str(json['category']).isEmpty
        ? AiRuleCategory.defaultValue
        : _str(json['category']),
    enabled: json['enabled'] == true || json['enabled'] == 'true',
    createdAt: _date(json['createdAt']),
  );

  AiRule copyWith({String? ruleText, String? category, bool? enabled}) =>
      AiRule(
        id: id,
        ruleText: ruleText ?? this.ruleText,
        category: category ?? this.category,
        enabled: enabled ?? this.enabled,
        createdAt: createdAt,
      );
}

// ============================================================
// FLAGGED REPLY
// ============================================================

class FlaggedReply {
  const FlaggedReply({
    required this.id,
    required this.aiReply,
    required this.clientCorrection,
    required this.suggestedRule,
    required this.category,
    this.createdAt,
  });

  final String id;
  final String aiReply;
  final String clientCorrection;
  final String suggestedRule;
  final String category;
  final DateTime? createdAt;

  factory FlaggedReply.fromJson(Map<String, dynamic> json) => FlaggedReply(
    id: _str(json['_id'] ?? json['id']),
    aiReply: _str(json['aiReply']),
    clientCorrection: _str(json['clientCorrection']),
    suggestedRule: _str(json['suggestedRule']),
    category: _str(json['category']).isEmpty
        ? AiRuleCategory.defaultValue
        : _str(json['category']),
    createdAt: _date(json['createdAt']),
  );
}

// ============================================================
// VOICE SETTINGS
// ============================================================

class VoiceSettings {
  const VoiceSettings({
    required this.voiceEnabled,
    required this.whatsappIntegrationEnabled,
    required this.defaultMessage,
  });

  final bool voiceEnabled;
  final bool whatsappIntegrationEnabled;
  final String defaultMessage;

  factory VoiceSettings.fromJson(Map<String, dynamic> json) => VoiceSettings(
    voiceEnabled: json['voiceEnabled'] == true,
    whatsappIntegrationEnabled: json['whatsappIntegrationEnabled'] == true,
    defaultMessage: _str(json['defaultMessage']),
  );

  VoiceSettings copyWith({
    bool? voiceEnabled,
    bool? whatsappIntegrationEnabled,
    String? defaultMessage,
  }) => VoiceSettings(
    voiceEnabled: voiceEnabled ?? this.voiceEnabled,
    whatsappIntegrationEnabled:
        whatsappIntegrationEnabled ?? this.whatsappIntegrationEnabled,
    defaultMessage: defaultMessage ?? this.defaultMessage,
  );
}
