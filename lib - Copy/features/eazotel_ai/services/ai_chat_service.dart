// ============================================================
// ASK EAZOTEL AI - SERVICE  (web: services/chatbot.service.js)
//
//   send         : POST   /api/v1/chatbot/chat
//   conversations: GET    /api/v1/chatbot/conversations?search=&limit=
//   conversation : GET    /api/v1/chatbot/conversations/{id}
//   rename / pin : PATCH  /api/v1/chatbot/conversations/{id}
//   remove       : DELETE /api/v1/chatbot/conversations/{id}
// All on BaseUrl.production2 with the Bearer token. Answers are { data: ... }.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/ai_chat_models.dart';

/// Answer of one question
class AiChatReply {
  const AiChatReply({
    required this.answer,
    required this.conversationId,
    required this.conversation,
    required this.userMessage,
    required this.assistant,
  });

  final String answer;
  final String conversationId;
  final AiConversation? conversation;
  final AiMessage? userMessage;
  final AiMessage assistant;
}

/// Error with the server's own reason + the saved conversation id (if any)
class AiChatError implements Exception {
  AiChatError(this.message, {this.status, this.conversationId});

  final String message;
  final int? status;

  /// the user message was saved before the model failed
  final String? conversationId;

  @override
  String toString() => message;
}

class AiChatService {
  AiChatService._();

  static const _base = BaseUrl.production2;

  static dynamic _data(String body) {
    final json = jsonDecode(body);
    return json is Map ? (json['data'] ?? json) : json;
  }

  /// Turns any failure into AiChatError with the backend's reason
  static Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AiChatError {
      rethrow;
    } on ApiException catch (e) {
      String message = e.message;
      String? conversationId;
      try {
        final json = jsonDecode(e.responseBody ?? '');
        if (json is Map) {
          message = (json['message'] ?? json['responseMessage'] ?? message)
              .toString();
          final data = json['data'];
          if (data is Map) conversationId = data['conversationId']?.toString();
        }
      } catch (_) {}
      throw AiChatError(
        message,
        status: e.statusCode,
        conversationId: conversationId,
      );
    } catch (e) {
      throw AiChatError(
        'Cannot reach the server. Please check your connection and try again.',
      );
    }
  }

  static Future<AiChatReply> send({
    required String message,
    required String hid,
    String? conversationId,
    required String clientMessageId,
  }) => _guard(() async {
    final res = await ApiClient.post(
      AiChatApiEndpoint.chat,
      baseUrl: _base,
      body: {
        'message': message,
        if (conversationId != null && conversationId.isNotEmpty)
          'conversationId': conversationId,
        'clientMessageId': clientMessageId,
        if (hid.isNotEmpty) 'hid': hid,
      },
    );
    final data = _data(res.body);
    if (data is! Map || data['answer'] is! String) {
      throw AiChatError(
        (data is Map ? data['message']?.toString() : null) ??
            'Invalid response from the AI.',
      );
    }
    final map = Map<String, dynamic>.from(data);

    AiMessage? msg(dynamic v) =>
        v is Map ? AiMessage.fromJson(Map<String, dynamic>.from(v)) : null;

    final sources = map['sources'];
    return AiChatReply(
      answer: map['answer'] as String,
      conversationId: map['conversationId']?.toString() ?? '',
      conversation: map['conversation'] is Map
          ? AiConversation.fromJson(
              Map<String, dynamic>.from(map['conversation']),
            )
          : null,
      userMessage: msg(map['userMessage']),
      assistant:
          msg(map['assistantMessage']) ??
          AiMessage(
            id: 'local-a-$clientMessageId',
            isUser: false,
            content: map['answer'] as String,
            sources: sources is List
                ? sources.map(AiMessage.sourceLabel).toList()
                : const [],
          ),
    );
  });

  static Future<List<AiConversation>> conversations({
    String? search,
  }) => _guard(() async {
    final q = (search ?? '').trim();
    final res = await ApiClient.get(
      q.isEmpty
          ? AiChatApiEndpoint.conversations
          : '${AiChatApiEndpoint.conversations}?search=${Uri.encodeQueryComponent(q)}',
      baseUrl: _base,
    );
    final data = _data(res.body);
    return data is List
        ? data
              .whereType<Map>()
              .map((e) => AiConversation.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : <AiConversation>[];
  });

  /// Messages of one conversation
  static Future<List<AiMessage>> messages(String id) => _guard(() async {
    final res = await ApiClient.get(
      AiChatApiEndpoint.conversation(id),
      baseUrl: _base,
    );
    final data = _data(res.body);
    final list = data is Map ? data['messages'] : null;
    return list is List
        ? list
              .whereType<Map>()
              .map((e) => AiMessage.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : <AiMessage>[];
  });

  static Future<void> update(String id, Map<String, dynamic> body) =>
      _guard(() async {
        await ApiClient.patch(
          AiChatApiEndpoint.conversation(id),
          baseUrl: _base,
          body: body,
        );
      });

  static Future<void> remove(String id) => _guard(() async {
    try {
      await ApiClient.delete(
        AiChatApiEndpoint.conversation(id),
        baseUrl: _base,
      );
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow; // already gone counts as deleted
    }
  });
}
