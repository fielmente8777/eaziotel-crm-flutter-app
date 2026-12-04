// ============================================================
// TEAM MANAGEMENT SERVICE  (web: redux/api/usersApi.js)
//   getMembers : GET  /user/<token>            -> {Status, data[]}
//   createUser : POST /user/create/<token>
//   editUser   : POST /user/edit/<token>
//   deleteUser : POST /user/delete/<emailId>
// Create / edit / delete answer {Message, Status}.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';

import '../models/team_member.dart';

class TeamManagementService {
  TeamManagementService._();

  static Future<String> _token() async {
    final token = await TokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      throw ApiException(
        message: 'Session expired. Please sign in again.',
        type: ApiExceptionType.unauthorized,
      );
    }
    return token;
  }

  static Future<List<TeamMember>> getMembers() async {
    final response = await ApiClient.get(
      '${AuthApiEndpoint.UserProfile}/${await _token()}',
      authenticated: false,
    );
    final json = jsonDecode(response.body);
    final data = json is Map ? json['data'] : null;
    return [
      if (data is List)
        for (final item in data)
          if (item is Map) TeamMember.fromJson(Map<String, dynamic>.from(item)),
    ].where((m) => !m.isViewer).toList();
  }

  static Future<String> createUser(Map<String, dynamic> body) async =>
      _post(TeamApiEndpoint.createUser(await _token()), body);

  static Future<String> editUser(Map<String, dynamic> body) async =>
      _post(TeamApiEndpoint.editUser(await _token()), body);

  static Future<String> deleteUser(String emailId) =>
      _post(TeamApiEndpoint.deleteUser(emailId), {});

  /// Status false ("User already exists ...") is thrown with its Message
  static Future<String> _post(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final response = await ApiClient.post(
      endpoint,
      baseUrl: BaseUrl.production,
      sensitive: true,
      body: body,
    );
    final json = jsonDecode(response.body);
    final message = json is Map ? '${json['Message'] ?? ''}'.trim() : '';
    if (json is Map && json['Status'] == false) {
      throw ApiException(
        message: message.isEmpty ? 'Something went wrong.' : message,
        type: ApiExceptionType.unknown,
        responseBody: response.body,
      );
    }
    return message;
  }

  static String errorText(Object e, String fallback) {
    if (e is ApiException) {
      try {
        final json = jsonDecode(e.responseBody ?? '');
        final message = json is Map ? '${json['Message'] ?? ''}'.trim() : '';
        if (message.isNotEmpty) return message;
      } catch (_) {}
      if (e.message.trim().isNotEmpty) return e.message;
    }
    return fallback;
  }
}
