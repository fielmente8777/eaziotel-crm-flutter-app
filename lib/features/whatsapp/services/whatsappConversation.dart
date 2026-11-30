import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/features/whatsapp/models/WhatsappMessagesResponseModel.dart';

/// Chat list + messages. Goes through ApiClient (token refresh, timeout,
/// readable ApiException) like every other API.
class WhatsappService {
  WhatsappService._();

  static Future<Map<String, dynamic>> getConversations({
    required String hid,
  }) async {
    final response = await ApiClient.get(
      '${WhatsappApiEndpoint.getConversations}?hid=$hid',
      baseUrl: BaseUrl.production2,
    );
    return _json(response.body);
  }

  static Future<WhatsappMessagesResponseModel> getConversationMessages({
    required String conversationId,
  }) async {
    final response = await ApiClient.get(
      WhatsappApiEndpoint.getMessages(conversationId),
      baseUrl: BaseUrl.production2,
    );
    return WhatsappMessagesResponseModel.fromJson(_json(response.body));
  }

  /// A 200 with a body that is not JSON (a proxy page) is an error too
  static Map<String, dynamic> _json(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map<String, dynamic>) return data;
    } catch (_) {}
    throw ApiException(
      message: 'The server sent an unexpected answer. Please try again.',
      type: ApiExceptionType.unknown,
    );
  }
}
