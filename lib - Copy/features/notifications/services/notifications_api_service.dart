import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/features/notifications/models/server_notification.dart';

/// Notification centre API (gian, same as the web bell).
class NotificationsApiService {
  NotificationsApiService._();

  static Map<String, dynamic> _result(String body) {
    final json = jsonDecode(body);
    return json is Map && json['result'] is Map
        ? Map<String, dynamic>.from(json['result'] as Map)
        : const {};
  }

  static String _query(Map<String, String?> params) => Uri(
    queryParameters: {
      for (final e in params.entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    },
  ).query;

  /// GET ?hid&status&category&cursor&limit
  static Future<NotificationPage> list({
    required String hid,
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  }) async {
    final query = _query({
      'hid': hid,
      'status': status,
      'category': category,
      'cursor': cursor,
      'limit': '$limit',
    });
    final response = await ApiClient.get(
      '${NotificationApiEndpoint.list}?$query',
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );
    final result = _result(response.body);
    final docs = result['docs'] is List ? result['docs'] as List : const [];

    return NotificationPage(
      items: docs
          .whereType<Map>()
          .map((e) => ServerNotification.fromJson(Map<String, dynamic>.from(e)))
          .where((n) => n.id.isNotEmpty)
          .toList(),
      nextCursor: result['nextCursor']?.toString(),
      hasMore: result['hasMore'] == true,
    );
  }

  static Future<UnreadCounts> unreadCount(String hid) async {
    final response = await ApiClient.get(
      '${NotificationApiEndpoint.unreadCount}?${_query({'hid': hid})}',
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );
    final result = _result(response.body);
    final byCategory = result['byCategory'] is Map
        ? (result['byCategory'] as Map).map(
            (k, v) => MapEntry('$k', int.tryParse('$v') ?? 0),
          )
        : <String, int>{};

    return UnreadCounts(
      total: int.tryParse('${result['total'] ?? 0}') ?? 0,
      byCategory: byCategory,
    );
  }

  static Future<void> markRead(String hid, List<String> ids) => ApiClient.patch(
    '${NotificationApiEndpoint.read}?${_query({'hid': hid})}',
    body: {'ids': ids},
    authenticated: true,
    baseUrl: BaseUrl.production2,
  );

  static Future<void> markUnread(String hid, String id) => ApiClient.patch(
    '${NotificationApiEndpoint.unread(id)}?${_query({'hid': hid})}',
    authenticated: true,
    baseUrl: BaseUrl.production2,
  );

  static Future<void> markAllRead(String hid, {String? category}) =>
      ApiClient.patch(
        '${NotificationApiEndpoint.readAll}?'
        '${_query({'hid': hid, 'category': category})}',
        authenticated: true,
        baseUrl: BaseUrl.production2,
      );

  /// Removes them for this user only (others in the team keep them)
  static Future<void> remove(String hid, List<String> ids) => ApiClient.delete(
    '${NotificationApiEndpoint.list}?${_query({'hid': hid})}',
    body: {'ids': ids},
    authenticated: true,
    baseUrl: BaseUrl.production2,
  );
}
