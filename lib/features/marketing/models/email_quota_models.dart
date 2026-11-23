// ============================================================
// SENDING HEALTH MODELS  (gian GET /email-marketing/quota, /quota/replies;
// web components/Email/EmailQuotaPanel.jsx)
// Only real data: what the mail server answered. No provider limits.
// ============================================================

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

int? _intOrNull(dynamic v) => v == null ? null : _int(v);

String _str(dynamic v) => v == null ? '' : '$v';

DateTime? _date(dynamic v) =>
    v == null ? null : DateTime.tryParse('$v')?.toLocal();

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];

/// ok / idle / slowed / limit_reached / blocked / login_failed
class QuotaStatus {
  const QuotaStatus({
    required this.level,
    required this.title,
    required this.detail,
    this.since,
    this.until,
  });

  final String level;
  final String title;
  final String detail;
  final DateTime? since;

  /// when sending should be possible again (after a "slow down")
  final DateTime? until;

  factory QuotaStatus.fromJson(dynamic json) {
    final m = _map(json);
    return QuotaStatus(
      level: _str(m['level']).isEmpty ? 'idle' : _str(m['level']),
      title: _str(m['title']),
      detail: _str(m['detail']),
      since: _date(m['since']),
      until: _date(m['until']),
    );
  }
}

class QuotaSender {
  const QuotaSender({
    required this.email,
    required this.host,
    required this.connected,
    required this.status,
    required this.provider,
  });

  final String email;
  final String host;

  /// own mailbox (true) or Eazotel's shared SES (false)
  final bool connected;
  final String status;
  final String provider;

  bool get broken => status == 'error';

  factory QuotaSender.fromJson(dynamic json) {
    final m = _map(json);
    return QuotaSender(
      email: _str(m['email']),
      host: _str(m['host']),
      connected: m['connected'] == true,
      status: _str(m['status']),
      provider: _str(m['provider']),
    );
  }
}

/// One answer of the mail server for one email
class QuotaReply {
  const QuotaReply({
    required this.at,
    required this.to,
    required this.ok,
    required this.kind,
    required this.response,
    required this.meaning,
    this.code,
  });

  final DateTime? at;
  final String to;
  final bool ok;

  /// accepted / rate_limited / daily_limit / blocked / login_failed /
  /// invalid_address / rejected / network / other
  final String kind;
  final int? code;

  /// the server's own words
  final String response;
  final String meaning;

  /// for the "already in the list" check while paging
  String get key => '${at?.toIso8601String()}|$to';

  factory QuotaReply.fromJson(Map<String, dynamic> m) => QuotaReply(
    at: _date(m['at']),
    to: _str(m['to']),
    ok: m['ok'] == true,
    kind: _str(m['kind']).isEmpty ? 'other' : _str(m['kind']),
    code: _intOrNull(m['code']),
    response: _str(m['response']),
    meaning: _str(m['meaning']),
  );
}

/// A campaign going out right now
class LiveCampaign {
  const LiveCampaign({
    required this.id,
    required this.subject,
    required this.status,
    required this.state,
    required this.total,
    required this.sent,
    required this.failed,
    required this.pending,
    required this.perFiveMinutes,
    required this.perHour,
    required this.recent,
    required this.next,
    this.lastSentAt,
  });

  final String id;
  final String subject;
  final String status;

  /// sending / waiting / stopping / stalled
  final String state;
  final int total;
  final int sent;
  final int failed;
  final int pending;
  final int perFiveMinutes;
  final int perHour;
  final DateTime? lastSentAt;

  /// the last emails that went out (newest first)
  final List<QuotaReply> recent;

  /// the next addresses in line
  final List<String> next;

  double get share =>
      total > 0 ? ((sent + failed) / total).clamp(0.0, 1.0) : 0.0;

  factory LiveCampaign.fromJson(Map<String, dynamic> m) => LiveCampaign(
    id: _str(m['id']),
    subject: _str(m['subject']).isEmpty ? 'Campaign' : _str(m['subject']),
    status: _str(m['status']),
    state: _str(m['state']).isEmpty ? 'waiting' : _str(m['state']),
    total: _int(m['total']),
    sent: _int(m['sent']),
    failed: _int(m['failed']),
    pending: _int(m['pending']),
    perFiveMinutes: _int(m['perFiveMinutes']),
    perHour: _int(m['perHour']),
    lastSentAt: _date(m['lastSentAt']),
    recent: _list(m['recent']).map(QuotaReply.fromJson).toList(),
    next: _list(
      m['next'],
    ).map((e) => _str(e['email'])).where((e) => e.isNotEmpty).toList(),
  );
}

class PausedCampaign {
  const PausedCampaign({
    required this.id,
    required this.subject,
    required this.pending,
    this.pauseReason = '',
    this.pausedAt,
  });

  final String id;
  final String subject;
  final int pending;
  final String pauseReason;
  final DateTime? pausedAt;

  factory PausedCampaign.fromJson(Map<String, dynamic> m) => PausedCampaign(
    id: _str(m['id']),
    subject: _str(m['subject']),
    pending: _int(m['pending']),
    pauseReason: _str(m['pauseReason']),
    pausedAt: _date(m['pausedAt']),
  );
}

class EmailQuota {
  const EmailQuota({
    required this.checkedAt,
    required this.status,
    required this.sender,
    required this.fiveMinutes,
    required this.hour,
    required this.day,
    required this.pending,
    required this.live,
    required this.replies,
    required this.repliesSource,
    required this.replyCounts,
    required this.paused,
    required this.note,
    this.lastReply,
    this.lastProblem,
    this.repliesNextBefore,
  });

  final DateTime? checkedAt;
  final QuotaStatus status;
  final QuotaSender sender;

  /// emails the mail server accepted in each window
  final int fiveMinutes;
  final int hour;
  final int day;

  /// waiting to send (pending + held)
  final int pending;
  final List<LiveCampaign> live;
  final QuotaReply? lastReply;
  final QuotaReply? lastProblem;

  /// first 50, newest first
  final List<QuotaReply> replies;

  /// 'event' (the mailer's own record) or 'recipient' (read from each email's row)
  final String repliesSource;

  /// cursor for the next 50 (null = no more)
  final String? repliesNextBefore;
  final Map<String, int> replyCounts;
  final List<PausedCampaign> paused;
  final String note;

  factory EmailQuota.fromJson(Map<String, dynamic> m) {
    final usage = _map(m['usage']);
    final last = m['lastReply'];
    final problem = m['lastProblem'];
    final next = _str(m['repliesNextBefore']);
    return EmailQuota(
      checkedAt: _date(m['checkedAt']),
      status: QuotaStatus.fromJson(m['status']),
      sender: QuotaSender.fromJson(m['sender']),
      fiveMinutes: _int(usage['fiveMinutes']),
      hour: _int(usage['hour']),
      day: _int(usage['day']),
      pending: _int(usage['pending']),
      live: _list(m['live']).map(LiveCampaign.fromJson).toList(),
      lastReply: last is Map ? QuotaReply.fromJson(Map.from(last)) : null,
      lastProblem: problem is Map
          ? QuotaReply.fromJson(Map.from(problem))
          : null,
      replies: _list(m['replies']).map(QuotaReply.fromJson).toList(),
      repliesSource: _str(m['repliesSource']).isEmpty
          ? 'event'
          : _str(m['repliesSource']),
      repliesNextBefore: next.isEmpty ? null : next,
      replyCounts: {
        for (final e in _map(m['replyCounts']).entries)
          if (_int(e.value) > 0) e.key: _int(e.value),
      },
      paused: _list(m['pausedCampaigns']).map(PausedCampaign.fromJson).toList(),
      note: _str(m['note']),
    );
  }
}

/// GET /quota/replies: the next page of older replies
class QuotaRepliesPage {
  const QuotaRepliesPage({required this.items, this.nextBefore});

  final List<QuotaReply> items;
  final String? nextBefore;

  factory QuotaRepliesPage.fromJson(Map<String, dynamic> m) {
    final next = _str(m['nextBefore']);
    return QuotaRepliesPage(
      items: _list(m['items']).map(QuotaReply.fromJson).toList(),
      nextBefore: next.isEmpty ? null : next,
    );
  }
}
