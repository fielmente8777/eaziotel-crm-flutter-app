// ============================================================
// AI TRAINING SERVICE  (web: redux/api/aiTrainingApi.js)
//   Chat rules  : /api/v1/ai-instructions
//   Voice rules : /api/v1/voice-instructions (+ /settings)
//   Flagged     : /api/v1/ai-feedback
// Every call takes the hotel (hid) + account (ndid). The server reads ndid
// from the login token too.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/ai_training_models.dart';

/// Chat (WhatsApp + website) or phone rules
enum AiRuleKind {
  chat(AiAssistantApiEndpoint.chatRules),
  voice(AiAssistantApiEndpoint.voiceRules);

  const AiRuleKind(this.endpoint);
  final String endpoint;
}

class AiAssistantApi {
  AiAssistantApi._();

  static dynamic decode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// The Node APIs answer { error, details? }; show that, else [fallback]
  static String errorText(Object e, String fallback) {
    if (e is ApiException) {
      final json = decode(e.responseBody ?? '');
      if (json is Map) {
        final error = '${json['error'] ?? json['message'] ?? ''}'.trim();
        final details = '${json['details'] ?? ''}'.trim();
        if (error.isNotEmpty && details.isNotEmpty) return '$error: $details';
        if (error.isNotEmpty) return error;
      }
      if (e.statusCode == 404) {
        return 'This arrives with the next server update.';
      }
      final message = e.message.trim();
      return message.isEmpty ? fallback : message;
    }
    return fallback;
  }

  static String query(Map<String, String> params) => params.entries
      .where((e) => e.value.isNotEmpty)
      .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
      .join('&');

  static List<Map<String, dynamic>> items(dynamic json) {
    final list = json is Map ? json['items'] : null;
    return list is List
        ? list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
        : const [];
  }
}

class AiTrainingService {
  AiTrainingService._();

  static String _q(String hid, String ndid) =>
      AiAssistantApi.query({'hid': hid, 'ndid': ndid});

  // ============================================================
  // RULES (chat or voice)
  // ============================================================

  static Future<List<AiRule>> getRules(
    AiRuleKind kind, {
    required String hid,
    required String ndid,
  }) async {
    final response = await ApiClient.get(
      '${kind.endpoint}?${_q(hid, ndid)}',
      baseUrl: BaseUrl.production2,
    );
    return AiAssistantApi.items(
      AiAssistantApi.decode(response.body),
    ).map(AiRule.fromJson).where((r) => r.id.isNotEmpty).toList();
  }

  static Future<void> addRule(
    AiRuleKind kind, {
    required String hid,
    required String ndid,
    required String ruleText,
    required String category,
    bool enabled = true,
  }) => ApiClient.post(
    '${kind.endpoint}?${AiAssistantApi.query({'hid': hid})}',
    baseUrl: BaseUrl.production2,
    body: {
      'hid': hid,
      'ndid': ndid,
      'ruleText': ruleText,
      'category': category,
      'enabled': enabled,
    },
  );

  /// Only the fields given are changed
  static Future<void> updateRule(
    AiRuleKind kind, {
    required String id,
    required String hid,
    required String ndid,
    String? ruleText,
    String? category,
    bool? enabled,
  }) => ApiClient.put(
    '${kind.endpoint}/${Uri.encodeComponent(id)}'
    '?${AiAssistantApi.query({'hid': hid})}',
    baseUrl: BaseUrl.production2,
    body: {
      'hid': hid,
      'ndid': ndid,
      'ruleText': ?ruleText,
      'category': ?category,
      'enabled': ?enabled,
    },
  );

  static Future<void> deleteRule(
    AiRuleKind kind, {
    required String id,
    required String hid,
    required String ndid,
  }) => ApiClient.delete(
    '${kind.endpoint}/${Uri.encodeComponent(id)}?${_q(hid, ndid)}',
    baseUrl: BaseUrl.production2,
  );

  // ============================================================
  // FLAGGED REPLIES
  // ============================================================

  static Future<List<FlaggedReply>> getFlagged({
    required String hid,
    required String ndid,
  }) async {
    final response = await ApiClient.get(
      '${AiAssistantApiEndpoint.feedback}?'
      '${AiAssistantApi.query({'hid': hid, 'ndid': ndid, 'status': 'pending'})}',
      baseUrl: BaseUrl.production2,
    );
    return AiAssistantApi.items(
      AiAssistantApi.decode(response.body),
    ).map(FlaggedReply.fromJson).where((r) => r.id.isNotEmpty).toList();
  }

  /// Turns the correction into a chat rule
  static Future<void> approveFlagged({
    required String id,
    required String hid,
    required String ndid,
    required String ruleText,
    required String category,
  }) => ApiClient.post(
    AiAssistantApiEndpoint.feedbackApprove(id),
    baseUrl: BaseUrl.production2,
    body: {
      'hid': hid,
      'ndid': ndid,
      'ruleText': ruleText,
      'category': category,
    },
  );

  static Future<void> rejectFlagged({
    required String id,
    required String hid,
    required String ndid,
  }) => ApiClient.post(
    AiAssistantApiEndpoint.feedbackReject(id),
    baseUrl: BaseUrl.production2,
    body: {'hid': hid, 'ndid': ndid},
  );

  // ============================================================
  // VOICE SETTINGS
  // ============================================================

  static Future<VoiceSettings?> getVoiceSettings({
    required String hid,
    required String ndid,
  }) async {
    final response = await ApiClient.get(
      '${AiAssistantApiEndpoint.voiceSettings}?${_q(hid, ndid)}',
      baseUrl: BaseUrl.production2,
    );
    final json = AiAssistantApi.decode(response.body);
    final settings = json is Map ? json['settings'] : null;
    return settings is Map
        ? VoiceSettings.fromJson(Map<String, dynamic>.from(settings))
        : null;
  }

  /// Only the fields given are changed
  static Future<void> updateVoiceSettings({
    required String hid,
    bool? voiceEnabled,
    bool? whatsappIntegrationEnabled,
    String? defaultMessage,
  }) => ApiClient.patch(
    '${AiAssistantApiEndpoint.voiceSettings}?${AiAssistantApi.query({'hid': hid})}',
    baseUrl: BaseUrl.production2,
    body: {
      'hid': hid,
      'voiceEnabled': ?voiceEnabled,
      'whatsappIntegrationEnabled': ?whatsappIntegrationEnabled,
      'defaultMessage': ?defaultMessage,
    },
  );
}
