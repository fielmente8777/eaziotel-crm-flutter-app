// ============================================================
// SEND NOTIFICATION (owner only) - API
// gian /api/v1/fcm/broadcast/* (owner list: PUSH_ADMIN_EMAILS).
// Called with the owner's own token, so it works while the owner is
// switched into a client account too.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/ai_assistant/services/knowledge_base_service.dart';

import '../models/push_broadcast_models.dart';

class PushBroadcastService {
  PushBroadcastService._();

  /// The owner's token while switched into a client; else the normal one
  static Future<String?> _token() => TokenStorage.getOwnerAccessToken();

  static Map<String, dynamic> _result(String body) {
    final json = jsonDecode(body);
    final result = json is Map ? json['result'] : null;
    if (json is! Map || json['success'] == false || result is! Map) {
      throw ApiException(
        message: 'Could not read the answer. Please try again.',
        type: ApiExceptionType.unknown,
        responseBody: body,
      );
    }
    return Map<String, dynamic>.from(result);
  }

  /// The server's own words ("Add a title." ...), else [fallback]
  static String errorText(Object e, String fallback) {
    if (e is! ApiException) return fallback;
    if (e.statusCode == 403) {
      return 'Only the Eazotel owner can send notifications.';
    }
    if (e.statusCode == 404) {
      return 'This needs the latest server. Please try again later.';
    }
    try {
      final json = jsonDecode(e.responseBody ?? '');
      final message = json is Map ? '${json['message'] ?? ''}' : '';
      if (message.trim().isNotEmpty) return message.trim();
    } catch (_) {}
    return e.message.trim().isEmpty ? fallback : e.message;
  }

  static Future<bool> isAllowed() async {
    final r = await ApiClient.get(
      PushApiEndpoint.broadcastAccess,
      accessToken: await _token(),
      baseUrl: BaseUrl.production2,
    );
    return _result(r.body)['allowed'] == true;
  }

  static Future<PushAudienceData> audience() async {
    final r = await ApiClient.get(
      PushApiEndpoint.broadcastAudience,
      accessToken: await _token(),
      baseUrl: BaseUrl.production2,
    );
    return PushAudienceData.fromJson(_result(r.body));
  }

  static Future<List<PushBroadcast>> history() async {
    final r = await ApiClient.get(
      '${PushApiEndpoint.broadcastHistory}?limit=50',
      accessToken: await _token(),
      baseUrl: BaseUrl.production2,
    );
    final items = _result(r.body)['items'];
    return items is List
        ? [
            for (final i in items.whereType<Map>())
              PushBroadcast.fromJson(Map<String, dynamic>.from(i)),
          ]
        : const [];
  }

  static Future<PushBroadcast> send({
    required String title,
    required String body,
    required PushAudience audience,
    List<String> emails = const [],
    String imageUrl = '',
    String url = '',
  }) async {
    final r = await ApiClient.post(
      PushApiEndpoint.broadcastSend,
      accessToken: await _token(),
      baseUrl: BaseUrl.production2,
      timeout: const Duration(seconds: 60),
      body: {
        'title': title,
        'body': body,
        'audience': audience.name,
        if (audience == PushAudience.users) 'emails': emails,
        if (imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        if (url.isNotEmpty) 'url': url,
      },
    );
    final b = _result(r.body)['broadcast'];
    if (b is! Map) {
      throw ApiException(
        message: 'Could not read the answer.',
        type: ApiExceptionType.unknown,
        responseBody: r.body,
      );
    }
    return PushBroadcast.fromJson(Map<String, dynamic>.from(b));
  }

  /// The picture goes to the same upload store as the knowledge base
  /// (POST /api/v1/uploads) and comes back as a https link
  static Future<String> uploadImage(String path) =>
      KnowledgeBaseService.uploadMedia(path);
}
