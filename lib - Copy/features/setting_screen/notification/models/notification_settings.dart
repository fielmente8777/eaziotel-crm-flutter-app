// ============================================================
// NOTIFICATION SETTINGS  (web: Settings/Notification/notificationUtils.js)
// GET /api/v1/setting/get-config?hid= -> result.docs
//   { config: { [source]: { email: [], phone: [], isEmailAllowed, isPhoneAllowed } },
//     callConfig: { enabled, configs: { [status]: { type, templateName, message, templateMeta } } } }
// ============================================================

import 'dart:convert';

import 'package:flutter/material.dart';

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<String> _strings(dynamic v) => v is List
    ? v.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList()
    : <String>[];

// ============================================================
// LEAD SOURCES + CHANNELS + CALL STATUSES (display order)
// ============================================================

class LeadSource {
  const LeadSource(this.key, this.label, this.description, this.icon);

  final String key;
  final String label;
  final String description;
  final IconData icon;

  static const all = [
    LeadSource(
      'webform',
      'Website forms',
      'Enquiries from your website',
      Icons.language_rounded,
    ),
    LeadSource(
      'eazbot',
      'Eazbot',
      'Leads captured by the chatbot',
      Icons.smart_toy_outlined,
    ),
    LeadSource(
      'whatsapp',
      'WhatsApp',
      'New WhatsApp conversations',
      Icons.chat_outlined,
    ),
    LeadSource('facebook', 'Facebook', 'Meta lead ads', Icons.facebook_rounded),
    LeadSource('google', 'Google', 'Google Ads leads', Icons.ads_click_rounded),
  ];
}

/// phone = WhatsApp alert, email = email alert
enum AlertChannel {
  phone('WhatsApp', 'WhatsApp'),
  email('Email', 'email');

  const AlertChannel(this.label, this.noun);

  final String label;
  final String noun;
}

class CallStatus {
  const CallStatus(this.key, this.label);

  final String key;
  final String label;

  static const all = [
    CallStatus('notAnswered', 'Not answered'),
    CallStatus('missedCall', 'Missed call'),
    CallStatus('busy', 'Busy'),
  ];
}

// ============================================================
// ONE SOURCE
// ============================================================

class SourceAlert {
  const SourceAlert({
    required this.email,
    required this.phone,
    required this.isEmailAllowed,
    required this.isPhoneAllowed,
  });

  final List<String> email;
  final List<String> phone;
  final bool isEmailAllowed;
  final bool isPhoneAllowed;

  bool isOn(AlertChannel c) =>
      c == AlertChannel.phone ? isPhoneAllowed : isEmailAllowed;

  List<String> people(AlertChannel c) =>
      c == AlertChannel.phone ? phone : email;

  SourceAlert withOn(AlertChannel c, bool on) => SourceAlert(
    email: email,
    phone: phone,
    isEmailAllowed: c == AlertChannel.email ? on : isEmailAllowed,
    isPhoneAllowed: c == AlertChannel.phone ? on : isPhoneAllowed,
  );

  SourceAlert withPeople(AlertChannel c, List<String> list) => SourceAlert(
    email: c == AlertChannel.email ? list : email,
    phone: c == AlertChannel.phone ? list : phone,
    isEmailAllowed: isEmailAllowed,
    isPhoneAllowed: isPhoneAllowed,
  );

  /// Alerts are on until someone switches them off (same rule as gian)
  factory SourceAlert.fromJson(Map<String, dynamic> json) => SourceAlert(
    email: _strings(json['email']),
    phone: _strings(json['phone']),
    isEmailAllowed: json['isEmailAllowed'] != false,
    isPhoneAllowed: json['isPhoneAllowed'] != false,
  );

  Map<String, dynamic> toJson() => {
    'email': email,
    'phone': phone,
    'isEmailAllowed': isEmailAllowed,
    'isPhoneAllowed': isPhoneAllowed,
  };
}

// ============================================================
// ONE CALL OUTCOME
// ============================================================

class CallFollowUp {
  const CallFollowUp({
    this.type = 'template',
    this.templateName = '',
    this.message = '',
    this.templateMeta,
    this.extra = const {},
  });

  final String type;
  final String templateName;
  final String message;
  final Map<String, dynamic>? templateMeta;

  /// fields the app does not use (flowId ...), sent back as they came
  final Map<String, dynamic> extra;

  CallFollowUp withTemplate(String name, Map<String, dynamic> meta) =>
      CallFollowUp(
        type: 'template',
        templateName: name,
        message: message,
        templateMeta: meta,
        extra: extra,
      );

  factory CallFollowUp.fromJson(Map<String, dynamic> json) => CallFollowUp(
    type: '${json['type'] ?? ''}'.isEmpty ? 'template' : '${json['type']}',
    templateName: '${json['templateName'] ?? ''}',
    message: '${json['message'] ?? ''}',
    templateMeta: json['templateMeta'] is Map
        ? Map<String, dynamic>.from(json['templateMeta'])
        : null,
    extra: Map.of(json)
      ..removeWhere(
        (k, _) => const {
          'type',
          'templateName',
          'message',
          'templateMeta',
        }.contains(k),
      ),
  );

  Map<String, dynamic> toJson() => {
    ...extra,
    'type': type,
    'templateName': templateName,
    'message': message,
    'templateMeta': templateMeta,
  };
}

// ============================================================
// ALL SETTINGS
// ============================================================

class NotificationSettings {
  const NotificationSettings({
    required this.sources,
    required this.callEnabled,
    required this.calls,
    this.callExtra = const {},
  });

  /// source key -> alert
  final Map<String, SourceAlert> sources;
  final bool callEnabled;

  /// call status key -> follow-up
  final Map<String, CallFollowUp> calls;

  /// callConfig fields the app does not use (_id ...)
  final Map<String, dynamic> callExtra;

  SourceAlert source(String key) => sources[key]!;

  NotificationSettings copyWith({
    Map<String, SourceAlert>? sources,
    bool? callEnabled,
    Map<String, CallFollowUp>? calls,
  }) => NotificationSettings(
    sources: sources ?? this.sources,
    callEnabled: callEnabled ?? this.callEnabled,
    calls: calls ?? this.calls,
    callExtra: callExtra,
  );

  NotificationSettings withSource(String key, SourceAlert value) =>
      copyWith(sources: {...sources, key: value});

  NotificationSettings withCall(String key, CallFollowUp value) =>
      copyWith(calls: {...calls, key: value});

  /// How many lead sources have this channel on
  int countOn(AlertChannel c) => sources.values.where((s) => s.isOn(c)).length;

  /// [docs] = result.docs; every source and call status filled in
  factory NotificationSettings.fromJson(Map<String, dynamic>? docs) {
    final config = _map(docs?['config']);
    final call = _map(docs?['callConfig']);
    final configs = _map(call['configs']);

    return NotificationSettings(
      sources: {
        for (final s in LeadSource.all)
          s.key: SourceAlert.fromJson(_map(config[s.key])),
      },
      callEnabled: call['enabled'] == true,
      calls: {
        for (final c in CallStatus.all)
          c.key: CallFollowUp.fromJson(_map(configs[c.key])),
      },
      callExtra: Map.of(call)
        ..removeWhere((k, _) => k == 'enabled' || k == 'configs'),
    );
  }

  /// Save body: {config, callConfig}
  Map<String, dynamic> toJson() => {
    'config': {for (final e in sources.entries) e.key: e.value.toJson()},
    'callConfig': {
      ...callExtra,
      'enabled': callEnabled,
      'configs': {for (final e in calls.entries) e.key: e.value.toJson()},
    },
  };

  /// Used to tell if there are unsaved changes
  String get signature => jsonEncode(toJson());
}
