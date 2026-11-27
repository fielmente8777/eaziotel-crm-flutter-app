// ============================================================
// INSTAGRAM DM SERVICE (production2, /api/v1/instagram)
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/instagram_models.dart';

class InstagramService {
  InstagramService._();

  static Map<String, dynamic> _result(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['result'] is Map) {
      return Map<String, dynamic>.from(decoded['result']);
    }
    return <String, dynamic>{};
  }

  /// The server's reason (Meta's text for a failed send) in plain words
  static String errorText(Object e) {
    if (e is ApiException) {
      try {
        final body = jsonDecode(e.responseBody ?? '');
        if (body is Map) {
          for (final k in ['responseMessage', 'message', 'error']) {
            final v = body[k];
            if (v is String && v.trim().isNotEmpty) return v.trim();
          }
        }
      } catch (_) {}
      return e.message;
    }
    return 'Something went wrong. Please try again.';
  }

  static List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
      : <Map<String, dynamic>>[];

  static Future<List<IgAccount>> getAccounts(String hid) async {
    final r = await ApiClient.get(
      InstagramApiEndpoint.accounts(hid),
      baseUrl: BaseUrl.production2,
    );
    return _list(_result(r.body)['accounts']).map(IgAccount.fromJson).toList();
  }

  static Future<List<IgConversation>> getConversations(String hid) async {
    final r = await ApiClient.get(
      InstagramApiEndpoint.conversations(hid),
      baseUrl: BaseUrl.production2,
    );
    return _list(
      _result(r.body)['conversations'],
    ).map(IgConversation.fromJson).toList();
  }

  static Future<List<IgMessage>> getMessages(String conversationId) async {
    final r = await ApiClient.get(
      InstagramApiEndpoint.messages(conversationId),
      baseUrl: BaseUrl.production2,
    );
    return _list(_result(r.body)['messages']).map(IgMessage.fromJson).toList();
  }

  /// text, or a file from the phone, or the ❤️ sticker.
  /// -> the saved message + who handles the chat now
  static Future<({IgMessage? message, IgHandling? handling})> send(
    String conversationId, {
    String? text,
    String? filePath,
    bool heart = false,
  }) async {
    final endpoint = InstagramApiEndpoint.messages(conversationId);
    final r = filePath != null
        ? await ApiClient.multipart(
            endpoint,
            fields: {if (text != null && text.isNotEmpty) 'text': text},
            files: [ApiUploadFile(field: 'file', path: filePath)],
            baseUrl: BaseUrl.production2,
          )
        : await ApiClient.post(
            endpoint,
            body: heart ? {'sticker': 'like_heart'} : {'text': text ?? ''},
            baseUrl: BaseUrl.production2,
          );
    final result = _result(r.body);
    final list = _list(result['messages']);
    final saved = list.isNotEmpty
        ? list.first
        : (result['message'] is Map
              ? Map<String, dynamic>.from(result['message'])
              : null);
    return (
      message: saved == null ? null : IgMessage.fromJson(saved),
      handling: result['handling'] is Map
          ? IgHandling.fromJson(result['handling'])
          : null,
    );
  }

  static Future<void> markRead(String conversationId) => ApiClient.patch(
    InstagramApiEndpoint.read(conversationId),
    baseUrl: BaseUrl.production2,
  );

  static Future<IgHandling> setHandling(String conversationId, bool ai) async {
    final r = await ApiClient.patch(
      InstagramApiEndpoint.handling(conversationId),
      body: {'mode': ai ? 'AI' : 'HUMAN'},
      baseUrl: BaseUrl.production2,
    );
    return IgHandling.fromJson(_result(r.body)['handling']);
  }

  /// -> the hotel's reaction now ('' = removed)
  static Future<String> react(String messageId, bool react) async {
    final r = await ApiClient.post(
      InstagramApiEndpoint.react(messageId),
      body: {'react': react},
      baseUrl: BaseUrl.production2,
    );
    final v = _result(r.body)['myReaction'];
    return v == null ? '' : v.toString();
  }

  /// Instagram AI agent turned on for this hotel (Pause / Resume AI shows then)
  static Future<bool> aiAgentEnabled(String hid) async {
    try {
      final r = await ApiClient.get(
        InstagramApiEndpoint.aiAgent(hid),
        baseUrl: BaseUrl.production2,
      );
      final config = _result(r.body)['config'];
      return config is Map && config['enabled'] == true;
    } catch (_) {
      return false;
    }
  }
}
