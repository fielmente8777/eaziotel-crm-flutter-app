// ============================================================
// EMAIL MARKETING SERVICE  (web: redux/api/emailMarketingApi.js)
// gian answers {success, result, message | responseMessage}.
// Every call takes the selected hotel's hid.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';

import '../models/email_address.dart';
import '../models/email_models.dart';
import '../models/email_quota_models.dart';

typedef Ep = MarketingApiEndpoint;

class EmailMarketingService {
  EmailMarketingService._();

  // ============================================================
  // HELPERS
  // ============================================================

  static String _q(String path, Map<String, Object?> params) {
    final query = params.entries
        .where((e) => e.value != null && '${e.value}'.isNotEmpty)
        .map((e) => '${e.key}=${Uri.encodeQueryComponent('${e.value}')}')
        .join('&');
    return query.isEmpty ? path : '$path?$query';
  }

  /// The `result` of an answer; throws with the server's message on failure
  static Map<String, dynamic> _result(String body) {
    final json = jsonDecode(body);
    if (json is! Map || json['success'] == false) {
      throw ApiException(
        message: _message(json) ?? 'Something went wrong. Please try again.',
        type: ApiExceptionType.unknown,
        responseBody: body,
      );
    }
    final result = json['result'];
    return result is Map ? Map<String, dynamic>.from(result) : {};
  }

  static String? _message(dynamic json) {
    if (json is! Map) return null;
    final result = json['result'];
    for (final v in [
      json['message'],
      if (result is Map) result['message'],
      json['responseMessage'],
      json['error'],
    ]) {
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }

  /// The server's own words for an error, else [fallback]
  static String errorText(Object e, String fallback) {
    if (e is ApiException) {
      try {
        final msg = _message(jsonDecode(e.responseBody ?? ''));
        if (msg != null) return msg;
      } catch (_) {}
      if (e.type == ApiExceptionType.noInternet) return e.message;
      if (e.type == ApiExceptionType.timeout) {
        return 'The server took too long to answer. Please try again.';
      }
    }
    return fallback;
  }

  static List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : const [];

  static Future<Map<String, dynamic>> _get(String url) async {
    final r = await ApiClient.get(url, baseUrl: BaseUrl.production2);
    return _result(r.body);
  }

  static Future<Map<String, dynamic>> _post(
    String url,
    Object body, {
    Duration? timeout,
  }) async {
    final r = await ApiClient.post(
      url,
      baseUrl: BaseUrl.production2,
      body: body,
      timeout: timeout,
    );
    return _result(r.body);
  }

  // ============================================================
  // CAMPAIGNS
  // ============================================================

  /// All campaigns in one go (web loads 500), newest first
  static Future<List<EmailCampaign>> getCampaigns(String hid) async {
    final result = await _get(
      _q(Ep.emailCampaigns, {'hid': hid, 'page': 1, 'limit': 500}),
    );
    return _list(result['doc']).map(EmailCampaign.fromJson).toList();
  }

  static Future<EmailCampaign?> getCampaign(String hid, String id) async {
    final result = await _get(_q(Ep.emailCampaign(id), {'hid': hid}));
    final doc = result['doc'];
    return doc is Map ? EmailCampaign.fromJson(Map.from(doc)) : null;
  }

  static Future<({List<CampaignRecipient> items, EmailPage page})>
  getRecipients(
    String hid,
    String id, {
    String status = '',
    int page = 1,
    int limit = 50,
  }) async {
    final result = await _get(
      _q(Ep.emailCampaignRecipients(id), {
        'hid': hid,
        'page': page,
        'limit': limit,
        'status': status,
      }),
    );
    return (
      items: _list(result['doc']).map(CampaignRecipient.fromJson).toList(),
      page: EmailPage.fromJson(result['pagination']),
    );
  }

  static Future<CampaignDelivery> getDelivery(String hid, String id) async =>
      CampaignDelivery.fromJson(
        await _get(_q(Ep.emailCampaignDelivery(id), {'hid': hid})),
      );

  /// Resend the failed ones + continue the unsent. Returns how many.
  static Future<int> retry(String hid, String id) async {
    final result = await _post(_q(Ep.emailCampaignRetry(id), {'hid': hid}), {
      'hid': hid,
    });
    final total = result['total'];
    return total is num ? total.toInt() : int.tryParse('$total') ?? 0;
  }

  // ============================================================
  // RECIPIENT BATCHES (who an email goes to)
  // ============================================================

  static ({String batchId, int count}) _batch(Map<String, dynamic> result) {
    final doc = result['doc'] is Map ? Map.from(result['doc']) : {};
    final id = '${doc['recipientBatchId'] ?? ''}';
    if (id.isEmpty) {
      throw ApiException(
        message: 'Could not prepare the recipients.',
        type: ApiExceptionType.unknown,
      );
    }
    final count = doc['count'];
    return (batchId: id, count: count is num ? count.toInt() : 0);
  }

  /// Last check before the server: accents removed, invalid ones never sent
  static Future<({String batchId, int count})> batchFromEmails(
    String hid,
    List<String> emails,
  ) async => _batch(
    await _post(Ep.emailBatchManual, {
      'hid': hid,
      'emails': cleanEmails(emails).valid,
    }),
  );

  static Future<({String batchId, int count})> batchFromLeads(
    String hid,
    List<String> leadIds,
  ) async =>
      _batch(await _post(Ep.emailBatchLeads, {'hid': hid, 'leadIds': leadIds}));

  /// Every lead matching [search]
  static Future<({String batchId, int count})> batchFromSearch(
    String hid,
    String search,
  ) async => _batch(
    await _post(Ep.emailBatchAllLeads, {'hid': hid, 'search': search}),
  );

  /// Leads that have an email address
  static Future<({List<LeadRecipient> items, EmailPage page})> getLeads(
    String hid, {
    int page = 1,
    int limit = 50,
    String search = '',
  }) async {
    final result = await _get(
      _q(Ep.emailRecipients, {
        'hid': hid,
        'page': page,
        'limit': limit,
        'search': search,
      }),
    );
    return (
      items: _list(result['doc']).map(LeadRecipient.fromJson).toList(),
      page: EmailPage.fromJson(result['pagination']),
    );
  }

  // ============================================================
  // CREATE + SEND
  // ============================================================

  /// Multipart (attachments). Returns the new campaign id.
  static Future<String> createCampaign({
    required String hid,
    required String name,
    required String subject,
    required String html,
    required String text,
    required String fromName,
    required String fromEmail,
    required List<String> batchIds,
    List<String> attachmentPaths = const [],
  }) async {
    final r = await ApiClient.multipart(
      Ep.emailCampaigns,
      baseUrl: BaseUrl.production2,
      fields: {
        'hid': hid,
        'name': name,
        'subject': subject,
        'html': html,
        'text': text,
        'fromName': fromName,
        'fromEmail': fromEmail,
        'recipientBatchIds': jsonEncode(batchIds),
      },
      files: [
        for (final path in attachmentPaths)
          ApiUploadFile(field: 'attachments', path: path),
      ],
    );
    final result = _result(r.body);
    final doc = result['doc'] is Map ? Map.from(result['doc']) : {};
    final campaign = doc['campaign'] is Map ? Map.from(doc['campaign']) : {};
    final id = '${campaign['_id'] ?? ''}';
    if (id.isEmpty) {
      throw ApiException(
        message: 'Could not create the campaign.',
        type: ApiExceptionType.unknown,
        responseBody: r.body,
      );
    }
    return id;
  }

  /// Returns when it starts: a new campaign waits a few minutes ("scheduled")
  /// so it can be undone; null = it started at once (a resume, older server)
  static Future<DateTime?> sendCampaign(String hid, String id) async {
    final result = await _post(Ep.emailCampaignSend(id), {'hid': hid});
    final doc = result['doc'];
    if (doc is! Map || '${doc['status']}' != 'scheduled') return null;
    final at = doc['scheduledAt'];
    return at == null ? null : DateTime.tryParse('$at')?.toLocal();
  }

  /// Undo during the wait: the campaign is deleted (nothing sent) and
  /// gian's copy of the email comes back. 409 once it started.
  static Future<Map<String, dynamic>> undoCampaign(
    String hid,
    String id,
  ) async {
    final result = await _post(_q(Ep.emailCampaignUndo(id), {'hid': hid}), {
      'hid': hid,
    });
    final restore = result['restore'];
    return restore is Map ? Map<String, dynamic>.from(restore) : {};
  }

  /// Skip the rest of the wait
  static Future<void> sendCampaignNow(String hid, String id) =>
      _post(_q(Ep.emailCampaignSendNow(id), {'hid': hid}), {'hid': hid});

  /// Stop a sending campaign. Returns the new status: "stopping" (the email in
  /// progress finishes first) or "paused". Pending ones wait for Start.
  static Future<String> stopCampaign(String hid, String id) async {
    final result = await _post(_q(Ep.emailCampaignStop(id), {'hid': hid}), {
      'hid': hid,
    });
    final status = '${result['status'] ?? ''}'.toLowerCase();
    return status.isEmpty ? 'stopping' : status;
  }

  /// Start a stopped / paused campaign: only pending (held) recipients go out,
  /// nobody gets it twice (web startEmailCampaign = send)
  static Future<void> startCampaign(String hid, String id) =>
      sendCampaign(hid, id);

  // ============================================================
  // SENDING HEALTH (what the mail server answered)
  // ============================================================

  static Future<EmailQuota> getQuota(String hid) async =>
      EmailQuota.fromJson(await _get(_q(Ep.emailQuota, {'hid': hid})));

  /// the next 50 replies older than [before], same source as the first page
  static Future<QuotaRepliesPage> getQuotaReplies(
    String hid, {
    required String before,
    required String source,
  }) async => QuotaRepliesPage.fromJson(
    await _get(
      _q(Ep.emailQuotaReplies, {
        'hid': hid,
        'before': before,
        'source': source,
      }),
    ),
  );

  /// The email being written, as "[Test] subject", to up to 5 addresses
  static Future<void> sendTest({
    required String hid,
    required List<String> to,
    required String subject,
    required String html,
    required String text,
    required String fromName,
    required String replyTo,
  }) => _post(_q(Ep.emailTest, {'hid': hid}), {
    'hid': hid,
    'to': to,
    'subject': subject,
    'html': html,
    'text': text,
    'fromName': fromName,
    'replyTo': replyTo,
  }, timeout: const Duration(seconds: 60));

  // ============================================================
  // FOOTER + FINAL EMAIL
  // ============================================================

  /// {footer: saved or null, defaults, html}
  static Future<Map<String, dynamic>> getFooter(String hid, String hotelName) =>
      _get(_q(Ep.emailFooter, {'hid': hid, 'hotelName': hotelName}));

  static Future<Map<String, dynamic>> saveFooter(
    String hid,
    String hotelName,
    Map<String, dynamic> footer,
  ) async {
    final r = await ApiClient.put(
      _q(Ep.emailFooter, {'hid': hid}),
      baseUrl: BaseUrl.production2,
      body: {'hid': hid, 'hotelName': hotelName, 'footer': footer},
    );
    return _result(r.body);
  }

  static Future<void> deleteFooter(String hid) async {
    final r = await ApiClient.delete(
      _q(Ep.emailFooter, {'hid': hid}),
      baseUrl: BaseUrl.production2,
    );
    _result(r.body);
  }

  /// The exact email guests get (device-optimized + footer).
  /// [footer] null = the saved one.
  static Future<String> render({
    required String hid,
    required String html,
    required String hotelName,
    String previewText = '',
    Map<String, dynamic>? footer,
  }) async {
    final result = await _post(_q(Ep.emailRender, {'hid': hid}), {
      'hid': hid,
      'html': html,
      'previewText': previewText,
      'hotelName': hotelName,
      'footer': ?footer,
    });
    return '${result['html'] ?? ''}';
  }

  // ============================================================
  // SENDER MAILBOX
  // ============================================================

  /// [active] = how campaigns go out now: 'ses' (Amazon, verified),
  /// 'mailbox' (own mail server) or 'eazotel' (support@eazotel.com)
  static Future<
    ({
      SenderMailbox? mailbox,
      SesSender? ses,
      String active,
      List<MailboxPreset> presets,
    })
  >
  getMailbox(String hid) async {
    final result = await _get(_q(Ep.senderMailbox, {'hid': hid}));
    final box = result['mailbox'];
    final ses = _ses(result);
    final mailbox = box is Map ? SenderMailbox.fromJson(Map.from(box)) : null;
    final active = '${result['active'] ?? ''}';
    return (
      mailbox: mailbox,
      ses: ses,
      active: active.isNotEmpty
          ? active
          : ses?.verified == true
          ? 'ses'
          : mailbox != null
          ? 'mailbox'
          : 'eazotel',
      presets: _list(result['presets']).map(MailboxPreset.fromJson).toList(),
    );
  }

  static SesSender? _ses(Map<String, dynamic> result) {
    final ses = result['ses'];
    return ses is Map
        ? SesSender.fromJson(Map<String, dynamic>.from(ses))
        : null;
  }

  // ---------- Amazon SES sender ----------

  /// Adds the domain / address to Amazon. A domain answers its DNS records,
  /// an address gets a verification link from Amazon.
  static Future<SesSender?> startSes(
    String hid, {
    required String kind,
    String? domain,
    required String fromEmail,
    String displayName = '',
  }) async {
    final result = await _post(_q(Ep.senderMailboxSes, {'hid': hid}), {
      'hid': hid,
      'kind': kind,
      'domain': ?domain,
      'fromEmail': fromEmail,
      'displayName': displayName,
    }, timeout: const Duration(seconds: 45));
    return _ses(result);
  }

  /// Asks Amazon whether it is verified yet
  static Future<SesSender?> checkSes(String hid) async {
    final result = await _post(_q(Ep.senderMailboxSesCheck, {'hid': hid}), {
      'hid': hid,
    }, timeout: const Duration(seconds: 45));
    return _ses(result);
  }

  /// Changes the From address / name of a verified sender
  static Future<SesSender?> updateSes(
    String hid, {
    String? fromEmail,
    String? displayName,
  }) async {
    final r = await ApiClient.put(
      _q(Ep.senderMailboxSes, {'hid': hid}),
      baseUrl: BaseUrl.production2,
      body: {'hid': hid, 'fromEmail': ?fromEmail, 'displayName': ?displayName},
    );
    return _ses(_result(r.body));
  }

  /// Stops sending through Amazon (back to the mail server, or via Eazotel)
  static Future<void> deleteSes(String hid) async {
    final r = await ApiClient.delete(
      _q(Ep.senderMailboxSes, {'hid': hid}),
      baseUrl: BaseUrl.production2,
    );
    _result(r.body);
  }

  /// Finds the provider of an address from its domain (null = not found)
  static Future<MailboxPreset?> detectMailbox(String hid, String email) async {
    final result = await _get(
      _q(Ep.senderMailboxDetect, {'hid': hid, 'email': email}),
    );
    final found = result['detected'];
    return found is Map ? MailboxPreset.fromJson(Map.from(found)) : null;
  }

  /// gian logs in first; a failed login comes back with a readable message.
  /// Sent with dart:io, not ApiClient.put, so the password is never printed.
  static Future<SenderMailbox?> saveMailbox(
    String hid,
    Map<String, dynamic> body,
  ) async {
    final token = await TokenStorage.getAccessToken();
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final uri = Uri.parse(
        '${BaseUrl.production2}${_q(Ep.senderMailbox, {'hid': hid})}',
      );
      final request = await client.putUrl(uri);
      request.headers
        ..contentType = ContentType.json
        ..set(HttpHeaders.authorizationHeader, 'Bearer ${token ?? ''}');
      request.write(jsonEncode({'hid': hid, ...body}));
      final response = await request.close().timeout(
        const Duration(seconds: 60),
      );
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 400) {
        throw ApiException(
          message: _message(_tryJson(text)) ?? 'Could not connect the mailbox.',
          statusCode: response.statusCode,
          type: ApiExceptionType.badRequest,
          responseBody: text,
        );
      }
      final box = _result(text)['mailbox'];
      return box is Map ? SenderMailbox.fromJson(Map.from(box)) : null;
    } on SocketException {
      throw ApiException(
        message: 'No internet connection.',
        type: ApiExceptionType.noInternet,
      );
    } finally {
      client.close();
    }
  }

  static dynamic _tryJson(String text) {
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteMailbox(String hid) async {
    final r = await ApiClient.delete(
      _q(Ep.senderMailbox, {'hid': hid}),
      baseUrl: BaseUrl.production2,
    );
    _result(r.body);
  }

  /// A test email through the mailbox (to itself). Returns where it went.
  static Future<String> testMailbox(String hid) async {
    final result = await _post(_q(Ep.senderMailboxTest, {'hid': hid}), {
      'hid': hid,
    }, timeout: const Duration(seconds: 60));
    return '${result['to'] ?? ''}';
  }

  // ============================================================
  // TEMPLATES
  // ============================================================

  static Future<({List<EmailTemplate> items, EmailPage page})> getTemplates(
    String hid, {
    int page = 1,
    int limit = 20,
    String search = '',
  }) async {
    final result = await _get(
      _q(Ep.emailTemplates, {
        'hid': hid,
        'page': page,
        'limit': limit,
        'search': search,
      }),
    );
    return (
      items: _list(result['doc']).map(EmailTemplate.fromJson).toList(),
      page: EmailPage.fromJson(result['pagination']),
    );
  }

  /// Create (no id) or update. Returns the saved template.
  static Future<EmailTemplate> saveTemplate(
    String hid,
    EmailTemplate template,
  ) async {
    final body = {'hid': hid, ...template.toJson()};
    final Map<String, dynamic> result;
    if (template.id.isEmpty) {
      result = await _post(_q(Ep.emailTemplates, {'hid': hid}), body);
    } else {
      final r = await ApiClient.patch(
        _q(Ep.emailTemplate(template.id), {'hid': hid}),
        baseUrl: BaseUrl.production2,
        body: body,
      );
      result = _result(r.body);
    }
    final doc = result['doc'];
    return doc is Map ? EmailTemplate.fromJson(Map.from(doc)) : template;
  }

  static Future<void> deleteTemplate(String hid, String id) async {
    final r = await ApiClient.delete(
      _q(Ep.emailTemplate(id), {'hid': hid}),
      baseUrl: BaseUrl.production2,
    );
    _result(r.body);
  }

  /// AI writes a template (20-60 s). [previous] = refine that one.
  static Future<EmailTemplate> generateTemplate({
    required String hid,
    required String prompt,
    required String tone,
    String brandName = '',
    String primaryColor = '',
    String logoUrl = '',
    String ctaText = '',
    String ctaUrl = '',
    EmailTemplate? previous,
  }) async {
    final result = await _post(
      _q(Ep.emailTemplateGenerate, {'hid': hid}),
      {
        'hid': hid,
        'prompt': prompt,
        'tone': tone,
        'brandName': brandName,
        'primaryColor': primaryColor,
        'logoUrl': logoUrl,
        'ctaText': ctaText,
        'ctaUrl': ctaUrl,
        if (previous != null)
          'previousTemplate': {
            'subject': previous.subject,
            'html': previous.html,
          },
      },
      timeout: const Duration(seconds: 120),
    );
    final doc = result['doc'];
    if (doc is! Map || '${doc['html'] ?? ''}'.isEmpty) {
      throw ApiException(
        message: 'Could not generate the template. Try again.',
        type: ApiExceptionType.unknown,
      );
    }
    return EmailTemplate.fromJson(Map.from(doc));
  }
}
