// ============================================================
// TRADE DIRECTORY SERVICE  (web redux/api/tradeDirectoryApi.js)
// gian-new (BaseUrl.gianNew, the app's own token): {success, data} or
// {success:false, error:{code, message}}. Email outreach goes through gian
// (production2) like any email campaign (web OutreachDialog).
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/trade_models.dart';

typedef _Ep = TradeDirectoryApiEndpoint;

class TradeDirectoryService {
  TradeDirectoryService._();

  static const _base = BaseUrl.gianNew;

  static dynamic _data(String body) {
    final json = jsonDecode(body);
    return json is Map && json.containsKey('data') ? json['data'] : json;
  }

  /// The server's message for a failed call (web tradeError), else [fallback]
  static String errorOf(
    Object e, [
    String fallback = 'Something went wrong. Please try again.',
  ]) {
    if (e is ApiException) {
      try {
        final json = jsonDecode(e.responseBody ?? '');
        if (json is Map) {
          final err = json['error'];
          final msg = err is Map
              ? err['message']
              : (err is String ? err : null);
          final text =
              '${msg ?? json['message'] ?? json['responseMessage'] ?? ''}'
                  .trim();
          if (text.isNotEmpty && text.length < 200) return text;
        }
      } catch (_) {}
    }
    if (isNetworkError(e)) {
      return "Can't reach the server. Check your connection.";
    }
    final text = errorText(e);
    return text == 'Something went wrong' ? fallback : text;
  }

  static String _q(String path, Map<String, Object?> params) {
    final clean = {
      for (final e in params.entries)
        if (e.value != null && '${e.value}'.isNotEmpty) e.key: '${e.value}',
    };
    return clean.isEmpty ? path : '$path?${Uri(queryParameters: clean).query}';
  }

  // ============================================================
  // ACCESS + CATEGORIES
  // ============================================================

  static Future<TradeAccess> getAccess() async {
    final r = await ApiClient.get(_Ep.access, baseUrl: _base);
    return TradeAccess.fromJson(_data(r.body));
  }

  static Future<TradeAccess> requestAccess(String note) async {
    final r = await ApiClient.post(
      _Ep.accessRequest,
      baseUrl: _base,
      body: {if (note.trim().isNotEmpty) 'note': note.trim()},
    );
    return TradeAccess.fromJson(_data(r.body));
  }

  static Future<List<TradeCategory>> getCategories() async {
    final r = await ApiClient.get(_Ep.categories, baseUrl: _base);
    final data = _data(r.body);
    return [
      if (data is List)
        for (final e in data)
          if (e is Map) TradeCategory.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  // ============================================================
  // LIST + COUNTS
  // ============================================================

  /// pool: directory (Eazotel's, masked) | mine (own contacts)
  static Future<TradePage> getPartners({
    required String pool,
    required TradeFilter filter,
    String? after,
    bool hidden = false,
    int limit = 50,
  }) async {
    final r = await ApiClient.get(
      _q(_Ep.partners, {
        'pool': pool,
        ...filter.toQuery(),
        'limit': limit,
        'after': after,
        if (hidden) 'hidden': 'true',
      }),
      baseUrl: _base,
    );
    return TradePage.fromJson(_data(r.body));
  }

  static Future<TradeFacets> getFacets(String pool) async {
    final r = await ApiClient.get(
      _q(_Ep.facets, {'pool': pool}),
      baseUrl: _base,
    );
    return TradeFacets.fromJson(_data(r.body));
  }

  // ============================================================
  // OWN CONTACTS
  // ============================================================

  /// -> "inserted" | "merged" | "duplicate" (server merges duplicates)
  static Future<String> addContact(Map<String, dynamic> body) async {
    final r = await ApiClient.post(_Ep.partners, baseUrl: _base, body: body);
    final data = _data(r.body);
    return data is Map ? '${data['result'] ?? 'inserted'}' : 'inserted';
  }

  static Future<void> editContact(String id, Map<String, dynamic> body) =>
      ApiClient.patch(_Ep.partner(id), baseUrl: _base, body: body);

  /// at most 1,000 ids a call; returns how many changed
  static Future<int> _inChunks(String url, List<String> ids) async {
    var total = 0;
    for (var i = 0; i < ids.length; i += 1000) {
      final chunk = ids.sublist(
        i,
        i + 1000 > ids.length ? ids.length : i + 1000,
      );
      final r = await ApiClient.post(url, baseUrl: _base, body: {'ids': chunk});
      final data = _data(r.body);
      if (data is Map && data.isNotEmpty) {
        final v = data.values.first;
        total += v is num ? v.toInt() : int.tryParse('$v') ?? 0;
      }
    }
    return total;
  }

  /// Eazotel's directory: hidden for this hotel only
  static Future<int> hide(List<String> ids) => _inChunks(_Ep.hide, ids);
  static Future<int> unhide(List<String> ids) => _inChunks(_Ep.unhide, ids);

  /// own contacts leave this hotel's list (Eazotel keeps the row)
  static Future<int> delete(List<String> ids) => _inChunks(_Ep.bulkDelete, ids);

  // ============================================================
  // IMPORT
  // ============================================================

  static Future<TradeImportJob> startImport({
    required String kind,
    String? fileName,
    String? url,
    int? expectedRows,
  }) async {
    final r = await ApiClient.post(
      _Ep.imports,
      baseUrl: _base,
      body: {
        'kind': kind,
        'fileName': ?fileName,
        'url': ?url,
        'expectedRows': ?expectedRows,
      },
    );
    return TradeImportJob.fromJson(_data(r.body));
  }

  static Future<TradeImportJob> sendRows(
    String id, {
    required List<String> headers,
    required List<List<String?>> rows,
    required bool last,
  }) async {
    final r = await ApiClient.post(
      _Ep.importRows(id),
      baseUrl: _base,
      body: {'headers': headers, 'rows': rows, 'last': last},
      timeout: const Duration(seconds: 90),
    );
    return TradeImportJob.fromJson(_data(r.body));
  }

  static Future<TradeImportJob> getImport(String id) async {
    final r = await ApiClient.get(_Ep.importJob(id), baseUrl: _base);
    return TradeImportJob.fromJson(_data(r.body));
  }

  static Future<void> cancelImport(String id) =>
      ApiClient.post(_Ep.importCancel(id), baseUrl: _base);

  // ============================================================
  // EMAIL OUTREACH (gian, the hotel's own email)
  // ============================================================

  static Map<String, dynamic> _doc(String body) {
    final json = jsonDecode(body);
    final result = json is Map ? json['result'] : null;
    final doc = result is Map ? result['doc'] : null;
    return doc is Map ? Map<String, dynamic>.from(doc) : {};
  }

  /// How many of them have an email and haven't opted out
  static Future<int> previewEmail(String hid, TradeAudience audience) async {
    final r = await ApiClient.post(
      _Ep.emailTradePreview,
      baseUrl: BaseUrl.production2,
      body: {'hid': hid, ...audience.toJson()},
    );
    final v = _doc(r.body)['reachable'];
    return v is num ? v.toInt() : int.tryParse('$v') ?? 0;
  }

  /// The email list (addresses stay on the server) -> batch id + count
  static Future<({String batchId, int count, String label})> emailBatch(
    String hid,
    TradeAudience audience,
  ) async {
    final r = await ApiClient.post(
      _Ep.emailTradeBatch,
      baseUrl: BaseUrl.production2,
      body: {'hid': hid, ...audience.toJson()},
      timeout: const Duration(minutes: 2),
    );
    final doc = _doc(r.body);
    final count = doc['count'];
    return (
      batchId: '${doc['recipientBatchId'] ?? ''}',
      count: count is num ? count.toInt() : int.tryParse('$count') ?? 0,
      label: '${doc['label'] ?? 'Trade partners'}',
    );
  }
}
