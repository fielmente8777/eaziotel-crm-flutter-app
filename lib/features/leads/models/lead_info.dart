// ============================================================
// LEAD INFO  (web pages/Leads/leadUtils.js)
// What the Lead Details page reads from a lead: clean values, the stay asked
// for, a form message as fields, follow-up state, source / tracking details.
// ============================================================

import 'package:intl/intl.dart';

import 'leads_responce_modle.dart';

/// One label + value row
typedef LeadFact = ({String label, String value});

class LeadInfo {
  LeadInfo._();

  /// Some sources save missing fields as the text "undefined" / "null"
  static String clean(Object? value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return const {'undefined', 'null', 'nan'}.contains(text.toLowerCase())
        ? ''
        : text;
  }

  static String name(LeadModel lead) {
    final n = clean(lead.name);
    if (n.isNotEmpty) return n;
    final full = clean(lead.otherDetails?['full_name']);
    return full.isNotEmpty ? full : 'Unknown';
  }

  static String phone(LeadModel lead) => clean(lead.contact);
  static String email(LeadModel lead) => clean(lead.email);

  /// Meta leads carry the time the form was filled in, which is the real one
  static DateTime? createdAt(LeadModel lead) =>
      parseDate(lead.meta?['created_time']) ??
      parseDate(lead.createdAt) ??
      parseDate(lead.createdAtDate);

  /// "facebook" is shown as "meta"
  static String sourceLabel(LeadModel lead) {
    final s = clean(lead.createdFrom);
    if (s.isEmpty) return '—';
    return (s == 'facebook' ? 'meta' : s).replaceAll('_', ' ');
  }

  static DateTime? parseDate(Object? value) {
    if (value == null) return null;
    if (value is Map && value[r'$date'] != null) {
      return parseDate(value[r'$date']);
    }
    return DateTime.tryParse(value.toString().trim())?.toLocal();
  }

  /// "Dec 03, 2026 · 05:35 PM"
  static String dateTime(DateTime? d) =>
      d == null ? '—' : DateFormat('MMM dd, yyyy · hh:mm a').format(d);

  /// "1 hour ago", "3 days ago", "just now"
  static String timeAgo(DateTime? d) {
    if (d == null) return '—';
    final diff = DateTime.now().difference(d);
    String unit(int n, String word) => '$n $word${n == 1 ? '' : 's'} ago';
    if (diff.isNegative || diff.inSeconds < 45) return 'just now';
    if (diff.inMinutes < 60) return unit(diff.inMinutes.clamp(1, 59), 'minute');
    if (diff.inHours < 24) return unit(diff.inHours, 'hour');
    if (diff.inDays < 30) return unit(diff.inDays, 'day');
    if (diff.inDays < 365) return unit(diff.inDays ~/ 30, 'month');
    return unit(diff.inDays ~/ 365, 'year');
  }

  /// "utm_source" -> "Utm Source"
  static String toLabel(String key) => key
      .replaceAll('?', '')
      .replaceAll('_', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');

  // ============================================================
  // FOLLOW UP
  // ============================================================

  /// "overdue" | "today" | "upcoming" | "" (none)
  static String followUpState(DateTime? at) {
    if (at == null) return '';
    final now = DateTime.now();
    if (at.year == now.year && at.month == now.month && at.day == now.day) {
      return 'today';
    }
    return at.isBefore(now) ? 'overdue' : 'upcoming';
  }

  // ============================================================
  // MESSAGE + STAY
  // ============================================================

  /// "check-in: 10/08/2026,check-out: 11/08/2026,number of guest: 5" ->
  /// fields. Empty when the message is ordinary text.
  static List<LeadFact> messageFields(String? message) {
    final parts = clean(
      message,
    ).split(RegExp(r'[,\n]')).map((p) => p.trim()).where((p) => p.isNotEmpty);
    final fields = <({String label, String value})>[];
    final pair = RegExp(r'^([^:]{1,40}):\s*(.*)$');
    for (final part in parts) {
      final m = pair.firstMatch(part);
      if (m != null) {
        fields.add((
          label: toLabel(m.group(1)!.trim().replaceAll(RegExp(r'[-\s]+'), '_')),
          value: clean(m.group(2)),
        ));
      } else if (fields.isNotEmpty) {
        // a comma inside a value ("services: Rooms, Spa")
        final last = fields.removeLast();
        fields.add((
          label: last.label,
          value: last.value.isEmpty ? part : '${last.value}, $part',
        ));
      } else {
        return const [];
      }
    }
    return fields.length >= 2 ? fields : const [];
  }

  static String _field(List<LeadFact> fields, List<String> words) {
    for (final f in fields) {
      final k = f.label.toLowerCase().replaceAll(' ', '');
      if (words.any(k.contains)) return f.value;
    }
    return '';
  }

  /// "10/08/2026" (day first) or an ISO date ("2026-08-10", with or
  /// without a time); the calendar day only
  static DateTime? _stayDate(String text) {
    final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
    if (iso != null) {
      return DateTime(
        int.parse(iso.group(1)!),
        int.parse(iso.group(2)!),
        int.parse(iso.group(3)!),
      );
    }
    final m = RegExp(r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})$').firstMatch(text);
    if (m != null) {
      return DateTime(
        int.parse(m.group(3)!),
        int.parse(m.group(2)!),
        int.parse(m.group(1)!),
      );
    }
    return DateTime.tryParse(text);
  }

  /// A stay date (check_in / check_out) as a day, or null
  static DateTime? parseStayDate(String value) =>
      value.trim().isEmpty ? null : _stayDate(value.trim());

  /// A stay date as "Wed, 10 Dec 2026" (as saved when it can't be read)
  static String stayDateText(String value) {
    final d = value.isEmpty ? null : _stayDate(value);
    return d == null ? value : DateFormat('EEE, d MMM yyyy').format(d);
  }

  /// The stay the lead asked for (check_in / check_out / number_of_guest on
  /// the lead, else read from its message)
  static ({String checkIn, String checkOut, String guests, int nights}) stay(
    LeadModel lead,
  ) {
    // the message's "name: value" pairs, then the form answers (other_details)
    final fields = [
      ...messageFields(lead.message),
      for (final e in (lead.otherDetails ?? const {}).entries)
        if (e.value is! Map && e.value is! List && clean(e.value).isNotEmpty)
          (label: toLabel(e.key), value: clean(e.value)),
    ];
    final checkIn = clean(lead.checkIn).isNotEmpty
        ? clean(lead.checkIn)
        : _field(fields, ['checkin', 'arrival']);
    final checkOut = clean(lead.checkOut).isNotEmpty
        ? clean(lead.checkOut)
        : _field(fields, ['checkout', 'departure']);
    final guests = clean(lead.numberOfGuest).isNotEmpty
        ? clean(lead.numberOfGuest)
        : _field(fields, ['guest', 'pax', 'people']);

    final from = checkIn.isEmpty ? null : _stayDate(checkIn);
    final to = checkOut.isEmpty ? null : _stayDate(checkOut);
    final days = from != null && to != null ? to.difference(from).inDays : 0;
    return (
      checkIn: checkIn,
      checkOut: checkOut,
      guests: guests,
      nights: days > 0 ? days : 0,
    );
  }

  // ============================================================
  // SOURCE & TRACKING
  // ============================================================

  /// The ad a Meta lead came from
  static List<LeadFact> campaign(LeadModel lead) {
    final m = lead.meta ?? const {};
    final rows = <LeadFact>[
      (
        label: 'Campaign',
        value: clean(m['campaign_name'] ?? lead.otherDetails?['campaign_name']),
      ),
      (label: 'Ad', value: clean(m['ad_name'])),
      (label: 'Campaign ID', value: clean(m['campaign_id'])),
      (label: 'Ad set ID', value: clean(m['adgroup_id'])),
      (label: 'Form ID', value: clean(m['form_id'])),
      (label: 'Lead ID', value: clean(m['leadgen_id'])),
    ];
    return rows.where((r) => r.value.isNotEmpty).toList();
  }

  static const _urlLabels = {
    'utm_source': 'Lead Source',
    'utm_medium': 'Marketing Type',
    'utm_campaign': 'Marketing Campaign',
    'utm_term': 'Search Keyword',
    'utm_content': 'Ad Version',
    'hsa_acc': 'Advertising Account',
    'hsa_cam': 'Campaign ID',
    'hsa_grp': 'Ad Group',
    'hsa_ad': 'Advertisement ID',
    'hsa_src': 'Traffic Source',
    'hsa_tgt': 'Target Audience',
    'hsa_kw': 'Keyword Triggered',
    'hsa_mt': 'Match Type',
    'hsa_net': 'Advertising Network',
    'hsa_ver': 'Tracking Version',
    'gad_source': 'Google Ad Source',
    'gad_campaignid': 'Google Campaign',
    'gbraid': 'Mobile Ad Tracking',
    'gclid': 'Google Click Reference',
  };

  static String sourceUrl(LeadModel lead) => clean(lead.sourceUrl);

  /// The tracking parameters of the page the lead came from
  static List<LeadFact> sourceUrlParams(LeadModel lead) {
    final uri = Uri.tryParse(sourceUrl(lead));
    if (uri == null || !uri.hasScheme) return const [];
    return [
      for (final e in uri.queryParameters.entries)
        (label: _urlLabels[e.key] ?? toLabel(e.key), value: e.value),
    ];
  }

  /// The visitor's device and location (IP addresses left out)
  static List<LeadFact> request(LeadModel lead) {
    final meta = lead.requestMetadata?.toJson() ?? const {};
    final geo = meta['geo'];
    final entries = <MapEntry<String, dynamic>>[
      ...meta.entries,
      if (geo is Map) ...geo.entries.map((e) => MapEntry('${e.key}', e.value)),
    ];
    return [
      for (final e in entries)
        if (!const {'ip', 'readme', 'geo'}.contains(e.key) &&
            clean(e.value).isNotEmpty)
          (label: toLabel(e.key), value: clean(e.value)),
    ];
  }

  /// Everything the form had (other_details), objects as text
  static List<LeadFact> formAnswers(LeadModel lead) => [
    for (final e in (lead.otherDetails ?? const {}).entries)
      if (e.value is Map || e.value is List || clean(e.value).isNotEmpty)
        (
          label: toLabel(e.key),
          value: e.value is Map || e.value is List
              ? '${e.value}'
              : clean(e.value),
        ),
  ];
}
