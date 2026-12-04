// ============================================================
// EMAIL MARKETING MODELS  (gian /api/v1/email-marketing)
// Field names from the web dashboard (redux/api/emailMarketingApi.js +
// components/Email/*) and real JSON of campaigns / recipients.
// ============================================================

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

String _str(dynamic v) => v == null ? '' : '$v';

bool _bool(dynamic v) => v == true || v == 'true';

DateTime? _date(dynamic v) {
  if (v is Map) v = v[r'$date'];
  return v == null ? null : DateTime.tryParse('$v')?.toLocal();
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

String _id(dynamic v) => v is Map ? _str(v[r'$oid']) : _str(v);

// ============================================================
// PAGING
// ============================================================

class EmailPage {
  const EmailPage({this.page = 1, this.total = 0, this.totalPages = 1});

  final int page;
  final int total;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory EmailPage.fromJson(dynamic json) {
    final m = _map(json);
    final page = _int(m['page']);
    final pages = _int(m['totalPages']);
    return EmailPage(
      page: page < 1 ? 1 : page,
      total: _int(m['total']),
      totalPages: pages < 1 ? 1 : pages,
    );
  }
}

// ============================================================
// CAMPAIGN
// ============================================================

class EmailStats {
  const EmailStats({
    this.sent = 0,
    this.delivered = 0,
    this.failed = 0,
    this.opened = 0,
    this.clicked = 0,
    this.unsubscribed = 0,
  });

  final int sent;
  final int delivered;
  final int failed;
  final int opened;
  final int clicked;
  final int unsubscribed;

  /// gian sends by SMTP, which never reports delivery, so `delivered` stays 0.
  /// Until a provider fills it, an email the server accepted counts (web deliveredCount).
  int get deliveredCount => delivered > 0 ? delivered : sent;

  factory EmailStats.fromJson(dynamic json) {
    final m = _map(json);
    return EmailStats(
      sent: _int(m['sent']),
      delivered: _int(m['delivered']),
      failed: _int(m['failed']),
      opened: _int(m['opened']),
      clicked: _int(m['clicked']),
      unsubscribed: _int(m['unsubscribed']),
    );
  }
}

/// draft / scheduled / sending / sent / paused / failed
class EmailCampaign {
  const EmailCampaign({
    required this.id,
    required this.name,
    required this.subject,
    required this.status,
    required this.recipientCount,
    required this.stats,
    this.fromName = '',
    this.fromEmail = '',
    this.html = '',
    this.createdAt,
    this.updatedAt,
    this.scheduledAt,
  });

  final String id;
  final String name;
  final String subject;
  final String status;
  final int recipientCount;
  final EmailStats stats;
  final String fromName;
  final String fromEmail;
  final String html;
  final DateTime? createdAt;

  /// the sending run touches it every minute (heartbeat)
  final DateTime? updatedAt;

  /// "scheduled": when it starts (the Undo window after Send)
  final DateTime? scheduledAt;

  /// waiting the few minutes before it goes out: Undo / Send now
  bool get isWaiting => status == 'scheduled';

  String get title =>
      subject.isNotEmpty ? subject : (name.isNotEmpty ? name : 'No subject');

  bool get isLive =>
      status == 'sending' || status == 'stopping' || status == 'scheduled';

  /// "stopping" with no sign of a run for 3 minutes (same rule as gian)
  bool get stuckStopping =>
      status == 'stopping' &&
      (updatedAt == null ||
          DateTime.now().difference(updatedAt!) > const Duration(minutes: 3));

  /// Stop / Start (or Undo / Send now while waiting) shows for these
  bool get hasRunControl =>
      status == 'sending' ||
      status == 'stopping' ||
      status == 'paused' ||
      status == 'scheduled';

  factory EmailCampaign.fromJson(Map<String, dynamic> json) => EmailCampaign(
    id: _id(json['_id']),
    name: _str(json['name']),
    subject: _str(json['subject']),
    status: _str(json['status']).toLowerCase(),
    recipientCount: _int(json['recipientCount']),
    stats: EmailStats.fromJson(json['stats']),
    fromName: _str(json['fromName']),
    fromEmail: _str(json['fromEmail']),
    html: _str(json['html']),
    createdAt: _date(json['createdAt']),
    updatedAt: _date(json['updatedAt']),
    scheduledAt: _date(json['scheduledAt']),
  );

  EmailCampaign withStatus(String value) => EmailCampaign(
    id: id,
    name: name,
    subject: subject,
    status: value,
    recipientCount: recipientCount,
    stats: stats,
    fromName: fromName,
    fromEmail: fromEmail,
    html: html,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
    scheduledAt: value == 'scheduled' ? scheduledAt : null,
  );
}

/// One person a campaign went to
class CampaignRecipient {
  const CampaignRecipient({
    required this.id,
    required this.email,
    required this.name,
    required this.status,
    this.error = '',
    this.sentAt,
    this.openedAt,
    this.clickedAt,
  });

  final String id;
  final String email;
  final String name;

  /// pending / sending / sent / delivered / opened / clicked / failed / bounced ...
  final String status;
  final String error;
  final DateTime? sentAt;
  final DateTime? openedAt;
  final DateTime? clickedAt;

  factory CampaignRecipient.fromJson(Map<String, dynamic> json) =>
      CampaignRecipient(
        id: _id(json['_id']),
        email: _str(json['email']),
        name: _str(json['name']),
        status: _str(json['status']).toLowerCase(),
        error: _str(json['error']),
        sentAt: _date(json['sentAt']),
        openedAt: _date(json['openedAt']),
        clickedAt: _date(json['clickedAt']),
      );
}

/// GET /campaigns/{id}/delivery: what didn't go out and whether it can be sent again
class CampaignDelivery {
  const CampaignDelivery({
    required this.status,
    this.pauseReason = '',
    this.stuck = false,
    this.pending = 0,
    this.failedRetryable = 0,
    this.failedPermanent = 0,
    this.canRetry = false,
  });

  final String status;
  final String pauseReason;
  final bool stuck;
  final int pending;
  final int failedRetryable;
  final int failedPermanent;
  final bool canRetry;

  bool get sending => (status == 'sending' || status == 'stopping') && !stuck;
  bool get paused => status == 'paused' || stuck;
  int get retryTotal => pending + failedRetryable;

  factory CampaignDelivery.fromJson(Map<String, dynamic> json) =>
      CampaignDelivery(
        status: _str(json['status']).toLowerCase(),
        pauseReason: _str(json['pauseReason']),
        stuck: _bool(json['stuck']),
        pending: _int(json['pending']),
        failedRetryable: _int(json['failedRetryable']),
        failedPermanent: _int(json['failedPermanent']),
        canRetry: _bool(json['canRetry']),
      );
}

// ============================================================
// LEADS WITH AN EMAIL (Leads tab)
// ============================================================

class LeadRecipient {
  const LeadRecipient({
    required this.id,
    required this.name,
    required this.email,
  });

  final String id;
  final String name;
  final String email;

  factory LeadRecipient.fromJson(Map<String, dynamic> json) => LeadRecipient(
    id: _id(json['id'] ?? json['_id']),
    name: _str(json['name']),
    email: _str(json['email']),
  );
}

// ============================================================
// TEMPLATE
// ============================================================

class EmailTemplate {
  const EmailTemplate({
    this.id = '',
    required this.name,
    this.subject = '',
    this.previewText = '',
    required this.html,
    this.prompt = '',
    this.updatedAt,
  });

  /// empty = not saved yet
  final String id;
  final String name;
  final String subject;
  final String previewText;
  final String html;
  final String prompt;
  final DateTime? updatedAt;

  EmailTemplate copyWith({
    String? id,
    String? name,
    String? subject,
    String? previewText,
    String? html,
    String? prompt,
  }) => EmailTemplate(
    id: id ?? this.id,
    name: name ?? this.name,
    subject: subject ?? this.subject,
    previewText: previewText ?? this.previewText,
    html: html ?? this.html,
    prompt: prompt ?? this.prompt,
    updatedAt: updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'subject': subject,
    'previewText': previewText,
    'html': html,
    'prompt': prompt,
  };

  factory EmailTemplate.fromJson(Map<String, dynamic> json) => EmailTemplate(
    id: _id(json['_id']),
    name: _str(json['name']),
    subject: _str(json['subject']),
    previewText: _str(json['previewText']),
    html: _str(json['html']),
    prompt: _str(json['prompt']),
    updatedAt: _date(json['updatedAt'] ?? json['createdAt']),
  );
}

// ============================================================
// SENDER MAILBOX (send from the hotel's own email)
// ============================================================

class MailServer {
  const MailServer({this.host = '', this.port = 0});

  final String host;
  final int port;

  factory MailServer.fromJson(dynamic json) {
    final m = _map(json);
    return MailServer(host: _str(m['host']), port: _int(m['port']));
  }

  Map<String, dynamic> toJson() => {'host': host, 'port': port};
}

class SenderMailbox {
  const SenderMailbox({
    required this.email,
    this.displayName = '',
    this.username = '',
    this.smtp = const MailServer(),
    this.imap = const MailServer(),
    this.saveToSent = true,
    this.status = '',
    this.lastError = '',
    this.providerSavesSent = false,
    this.sentFolder = '',
    this.lastSentCopyError = '',
  });

  final String email;
  final String displayName;
  final String username;
  final MailServer smtp;
  final MailServer imap;
  final bool saveToSent;

  /// "error" = the mailbox refused the login, needs a new password
  final String status;
  final String lastError;
  final bool providerSavesSent;
  final String sentFolder;
  final String lastSentCopyError;

  bool get broken => status == 'error';

  factory SenderMailbox.fromJson(Map<String, dynamic> json) => SenderMailbox(
    email: _str(json['email']),
    displayName: _str(json['displayName']),
    username: _str(json['username']),
    smtp: MailServer.fromJson(json['smtp']),
    imap: MailServer.fromJson(json['imap']),
    saveToSent: json['saveToSent'] != false,
    status: _str(json['status']).toLowerCase(),
    lastError: _str(json['lastError']),
    providerSavesSent: _bool(json['providerSavesSent']),
    sentFolder: _str(json['sentFolder']),
    lastSentCopyError: _str(json['lastSentCopyError']),
  );
}

// ============================================================
// AMAZON SES SENDER  (gian services/sesSender, web SesSenderDialog.jsx)
// The hotel's own domain / address verified in Eazotel's Amazon SES.
// ============================================================

/// One DNS record the hotel adds where its domain is managed
class SesRecord {
  const SesRecord({
    required this.type,
    required this.name,
    required this.value,
    this.purpose = '',
    this.required = true,
  });

  final String type;
  final String name;
  final String value;
  final String purpose;
  final bool required;

  /// The Name without `.domain`: every DNS panel adds the domain itself,
  /// so pasting the full name gives "...domain.com.domain.com"
  String hostFor(String domain) =>
      domain.isNotEmpty && name.toLowerCase().endsWith('.$domain')
      ? name.substring(0, name.length - domain.length - 1)
      : name;

  factory SesRecord.fromJson(Map<String, dynamic> json) => SesRecord(
    type: _str(json['type']),
    name: _str(json['name']),
    value: _str(json['value']),
    purpose: _str(json['purpose']),
    required: json['required'] != false,
  );
}

/// Where the domain's DNS is (from its nameservers): a link to that DNS page
/// and how to add the records there
class DnsProviderInfo {
  const DnsProviderInfo({
    required this.name,
    this.id = '',
    this.url = '',
    this.managedByEazotel = false,
    this.steps = const [],
  });

  final String id;
  final String name;
  final String url;

  /// the zone is in Eazotel's own Route 53: our team adds the records
  final bool managedByEazotel;
  final List<String> steps;

  factory DnsProviderInfo.fromJson(Map<String, dynamic> json) =>
      DnsProviderInfo(
        id: _str(json['id']),
        name: _str(json['name']),
        url: _str(json['url']),
        managedByEazotel: _bool(json['managedByEazotel']),
        steps: json['steps'] is List
            ? (json['steps'] as List).map(_str).toList()
            : const [],
      );
}

class SesSender {
  const SesSender({
    required this.kind,
    required this.identity,
    this.domain = '',
    this.fromEmail = '',
    this.displayName = '',
    this.status = 'pending',
    this.signing = false,
    this.records = const [],
    this.lastError = '',
    this.verifiedAt,
    this.dnsProvider,
  });

  /// 'domain' | 'email'
  final String kind;
  final String identity;
  final String domain;
  final String fromEmail;
  final String displayName;

  /// 'pending' | 'verified' | 'failed'
  final String status;

  /// signed with the hotel's own domain: no "via amazonses.com" in Gmail
  final bool signing;
  final List<SesRecord> records;
  final String lastError;
  final DateTime? verifiedAt;
  final DnsProviderInfo? dnsProvider;

  bool get isDomain => kind == 'domain';
  bool get verified => status == 'verified';
  bool get failed => status == 'failed';

  String get from =>
      displayName.isNotEmpty ? '$displayName <$fromEmail>' : fromEmail;

  /// an address verified by link: Gmail shows "via amazonses.com" until its
  /// domain's records are added (optional)
  bool get showVia => verified && !isDomain && !signing && records.isNotEmpty;

  /// still waiting for Amazon (verification or the optional records)
  bool get waiting => !verified || showVia;

  factory SesSender.fromJson(Map<String, dynamic> json) {
    final dns = json['dnsProvider'];
    return SesSender(
      kind: _str(json['kind']).isEmpty ? 'domain' : _str(json['kind']),
      identity: _str(json['identity']),
      domain: _str(json['domain']).toLowerCase(),
      fromEmail: _str(json['fromEmail']),
      displayName: _str(json['displayName']),
      status: _str(json['status']).isEmpty
          ? 'pending'
          : _str(json['status']).toLowerCase(),
      signing: _bool(json['signing']),
      records: json['records'] is List
          ? (json['records'] as List)
                .whereType<Map>()
                .map((e) => SesRecord.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      lastError: _str(json['lastError']),
      verifiedAt: _date(json['verifiedAt']),
      dnsProvider: dns is Map
          ? DnsProviderInfo.fromJson(Map<String, dynamic>.from(dns))
          : null,
    );
  }
}

/// A provider (Gmail, One.com ...) with its servers, from gian. Also what
/// /sender-mailbox/detect finds for an address.
class MailboxPreset {
  const MailboxPreset({
    required this.id,
    required this.label,
    this.smtp = const MailServer(),
    this.imap = const MailServer(),
    this.autoSavesSent = false,
    this.passwordHint = '',
    this.featured = true,
    this.known = true,
  });

  final String id;
  final String label;
  final MailServer smtp;
  final MailServer imap;
  final bool autoSavesSent;
  final String passwordHint;
  final bool featured;

  /// detect only: false = the provider was not recognised
  final bool known;

  factory MailboxPreset.fromJson(Map<String, dynamic> json) => MailboxPreset(
    id: _str(json['id'] ?? json['presetId']),
    label: _str(json['label']),
    smtp: MailServer.fromJson(json['smtp']),
    imap: MailServer.fromJson(json['imap']),
    autoSavesSent: _bool(json['autoSavesSent']),
    passwordHint: _str(json['passwordHint']),
    featured: json['featured'] != false,
    known: json['known'] != false,
  );
}

// ============================================================
// FOOTER (under every campaign / newsletter)
// ============================================================

class EmailFooter {
  static const textKeys = [
    'companyName',
    'logoUrl',
    'address',
    'phone',
    'email',
    'website',
    'message',
  ];

  static const socials = <String, String>{
    'facebook': 'Facebook',
    'instagram': 'Instagram',
    'tripadvisor': 'Tripadvisor',
    'whatsapp': 'WhatsApp',
    'youtube': 'YouTube',
    'tiktok': 'TikTok',
    'x': 'X',
    'linkedin': 'LinkedIn',
  };

  /// defaults + saved footer, as the web does
  static Map<String, dynamic> merge(dynamic defaults, dynamic saved) {
    final d = _map(defaults);
    final s = _map(saved);
    return {
      ...d,
      ...s,
      'socials': {..._map(d['socials']), ..._map(s['socials'])},
    };
  }
}
