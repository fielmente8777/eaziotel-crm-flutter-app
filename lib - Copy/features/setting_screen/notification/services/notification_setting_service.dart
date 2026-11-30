// ============================================================
// NOTIFICATION SETTING SERVICE  (web: redux/api/notificationApi.js)
//   getSettings  : GET  /api/v1/setting/get-config?hid=
//   saveSettings : POST /api/v1/setting/update-config?hid=  {config, callConfig}
//   setWhatsappAlerts : PUT whatsapp automessageConfig {notification: {enable}}
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../../whatsapp/services/whatsapp_setting_service.dart';
import '../models/notification_settings.dart';

class NotificationSettingService {
  NotificationSettingService._();

  static Future<NotificationSettings> getSettings(String hid) async {
    final response = await ApiClient.get(
      '${SettingApiEndpoint.getConfig}?hid=$hid',
      baseUrl: BaseUrl.production2,
    );
    final json = jsonDecode(response.body);
    final docs = json is Map && json['result'] is Map
        ? json['result']['docs']
        : null;
    return NotificationSettings.fromJson(
      docs is Map ? Map<String, dynamic>.from(docs) : null,
    );
  }

  static Future<void> saveSettings(
    String hid,
    NotificationSettings settings,
  ) async {
    final response = await ApiClient.post(
      '${SettingApiEndpoint.updateConfig}?hid=$hid',
      baseUrl: BaseUrl.production2,
      body: settings.toJson(),
    );
    final json = jsonDecode(response.body);
    if (json is Map && json['success'] == false) {
      throw ApiException(
        message: '${json['responseMessage'] ?? 'Could not save.'}',
        type: ApiExceptionType.unknown,
        responseBody: response.body,
      );
    }
  }

  /// Saved on the WhatsApp account, not in the settings above
  static Future<void> setWhatsappAlerts({
    required String phoneNumberId,
    required bool enable,
  }) async {
    final result = await WhatsappSettingService.updateAutoMessageConfig(
      phoneNumberId: phoneNumberId,
      body: {
        'notification': {'enable': enable},
      },
    );
    if (result.success == false) {
      throw ApiException(
        message: 'Could not change WhatsApp alerts.',
        type: ApiExceptionType.unknown,
      );
    }
  }

  static String errorText(Object e, String fallback) {
    if (e is! ApiException) return fallback;
    try {
      final json = jsonDecode(e.responseBody ?? '');
      final message = json is Map ? '${json['responseMessage'] ?? ''}' : '';
      if (message.trim().isNotEmpty) return message.trim();
    } catch (_) {}
    return fallback;
  }
}
