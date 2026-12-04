// ============================================================
// TEAM ACTIVITY  (web: UserMgmt/components/TeamActivity.jsx,
// ActivityDetailDialog.jsx). gian-new GET /api/v1/team/activity ->
// {items, nextCursor}. Item = {id, at, hid, ip, actor {kind, id, email,
// name}, source, action, summary, details}. Names from gian-new team.dto.ts.
// ============================================================

import 'package:flutter/material.dart';

String _str(dynamic v) => v == null ? '' : '$v'.trim();

const _actionText = {
  'member.signed_in': 'Signed in',
  'member.signed_out': 'Signed out',
  'team.member_added': 'Added a team member',
  'team.member_updated': 'Changed a team member',
  'team.member_removed': 'Removed a team member',
  'team.welcome_email_requested': 'Sent a sign-in email',
  'viewer.page_opened': 'Opened a page',
  'viewer.leads_exported': 'Exported leads',
  'viewer.lead_opened': 'Opened a lead',
  'viewer.recording_played': 'Played a call recording',
  'viewer.export_code_requested': 'Asked for the export code',
};

/// Detail keys in people's words; anything else shows its own key
const activityDetailLabels = {
  'viewer': 'View-only login',
  'name': 'Name',
  'leadId': 'Lead',
  'callSid': 'Call',
  'page': 'Page',
  'label': 'Action',
  'endpoint': 'Changed through',
  'created_from': 'Source filter',
  'stage': 'Stage filter',
  'source': 'Source filter',
  'assignee': 'Attempted-by filter',
  'from': 'From',
  'to': 'To',
  'search': 'Search',
  'access': 'Can see',
  'typed': 'Password typed by hand',
  'typedPassword': 'Password typed by hand',
};

const activitySourceText = {
  'dashboard': 'Dashboard',
  'admin': 'Eazotel team (admin panel)',
  'server': 'System',
};

class TeamActivityItem {
  const TeamActivityItem({
    required this.id,
    required this.at,
    required this.action,
    this.summary = '',
    this.hid = '',
    this.ip = '',
    this.source = '',
    this.actorKind = '',
    this.actorName = '',
    this.actorEmail = '',
    this.details = const {},
  });

  final String id;
  final DateTime at;
  final String action;
  final String summary;
  final String hid;
  final String ip;
  final String source;
  final String actorKind;
  final String actorName;
  final String actorEmail;
  final Map<String, dynamic> details;

  bool get byViewer =>
      action.startsWith('viewer.') || details['viewer'] != null;

  /// The list's wording (web describe)
  String get text {
    if (summary.isNotEmpty) return summary;
    if (action == 'dashboard.action') {
      final label = _str(details['label']);
      return label.isNotEmpty ? 'Saved: $label' : 'Made a change';
    }
    return _actionText[action] ?? action;
  }

  String get who => actorName.isNotEmpty
      ? actorName
      : actorEmail.isNotEmpty
      ? actorEmail
      : 'Someone';

  IconData get icon => byViewer
      ? Icons.visibility_outlined
      : action == 'member.signed_in'
      ? Icons.login_rounded
      : action.startsWith('team.')
      ? Icons.manage_accounts_outlined
      : Icons.touch_app_outlined;

  bool matches(String search) {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      text,
      actorName,
      actorEmail,
    ].any((v) => v.toLowerCase().contains(q));
  }

  factory TeamActivityItem.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'] is Map ? json['actor'] as Map : const {};
    return TeamActivityItem(
      id: _str(json['id'] ?? json['_id']),
      at: DateTime.tryParse(_str(json['at']))?.toLocal() ?? DateTime.now(),
      action: _str(json['action']),
      summary: _str(json['summary']),
      hid: _str(json['hid']),
      ip: _str(json['ip']),
      source: _str(json['source']),
      actorKind: _str(actor['kind']),
      actorName: _str(actor['name']),
      actorEmail: _str(actor['email']),
      details: json['details'] is Map
          ? Map<String, dynamic>.from(json['details'])
          : const {},
    );
  }
}

class TeamActivityPage {
  const TeamActivityPage(this.items, this.nextCursor);
  final List<TeamActivityItem> items;
  final String? nextCursor;

  factory TeamActivityPage.fromJson(dynamic json) {
    final map = json is Map ? json : const {};
    final cursor = _str(map['nextCursor']);
    return TeamActivityPage([
      for (final x in map['items'] is List ? map['items'] as List : const [])
        if (x is Map) TeamActivityItem.fromJson(Map<String, dynamic>.from(x)),
    ], cursor.isEmpty ? null : cursor);
  }
}

/// A detail value in people's words
String activityValue(dynamic v) {
  if (v == null || v == '') return '—';
  if (v is bool) return v ? 'Yes' : 'No';
  return '$v';
}
